//! UNITECH Remote: audio pipeline diagnostics (voice chat and remote audio).
//!
//! Counts what passes through each stage of the existing RustDesk audio path, per process,
//! and writes one summary line to the log every few seconds while audio is active:
//!
//! `[audio-diag] cap=<samples> lvl=<dBFS> peak=<dBFS> enc=<packets> tx_voice=<packets>
//!  rx=<packets> dec=<samples> drop_not_ready=<packets> out_cb=<callbacks>
//!  out_pcm=<samples> out_silence=<samples> err=<count>`
//!
//! Only counters and signal levels are kept: no audio content is stored or logged.
use hbb_common::log;
use std::sync::{
    atomic::{AtomicBool, AtomicU64, Ordering},
    Mutex,
};
use std::time::{Duration, Instant};

const REPORT_INTERVAL: Duration = Duration::from_secs(5);

#[derive(Default)]
struct Level {
    sum_sq: f64,
    n: u64,
    peak: f32,
}

static CAPTURED: AtomicU64 = AtomicU64::new(0);
static ENCODED: AtomicU64 = AtomicU64::new(0);
static VOICE_TX: AtomicU64 = AtomicU64::new(0);
static RECEIVED: AtomicU64 = AtomicU64::new(0);
static DECODED: AtomicU64 = AtomicU64::new(0);
static DROPPED_NOT_READY: AtomicU64 = AtomicU64::new(0);
static OUT_CALLBACKS: AtomicU64 = AtomicU64::new(0);
static OUT_PCM: AtomicU64 = AtomicU64::new(0);
static OUT_SILENCE: AtomicU64 = AtomicU64::new(0);
static ERRORS: AtomicU64 = AtomicU64::new(0);
/// Set when opening the capture device failed because Windows refused access (microphone
/// privacy: "Let desktop apps access your microphone" off for this user).
static CAPTURE_ACCESS_DENIED: AtomicBool = AtomicBool::new(false);
/// Set after the "digital silence" warning was raised for the current voice call.
static SILENCE_NOTIFIED: AtomicBool = AtomicBool::new(false);

lazy_static::lazy_static! {
    static ref LEVEL: Mutex<Level> = Default::default();
    static ref LAST_REPORT: Mutex<Option<Instant>> = Default::default();
    /// Start of the current run of captured blocks that are exactly zero (no signal at all).
    /// A working microphone always carries some noise; pure zeros mean Windows or the driver is
    /// feeding silence (privacy block, muted/disabled endpoint, wrong default input device).
    static ref ZERO_SINCE: Mutex<Option<Instant>> = Default::default();
    static ref OPENED_DEVICE: Mutex<Option<(String, bool)>> = Default::default();
}

/// Captured PCM (any input device: microphone during a voice call, loopback otherwise).
/// Runs on the device's real-time callback: atomics and a non-blocking lock only, no logging.
pub fn on_capture(samples: &[f32]) {
    if samples.is_empty() {
        return;
    }
    CAPTURED.fetch_add(samples.len() as u64, Ordering::Relaxed);
    let (mut sum_sq, mut peak) = (0f64, 0f32);
    for s in samples {
        sum_sq += (*s as f64) * (*s as f64);
        peak = peak.max(s.abs());
    }
    if let Ok(mut l) = LEVEL.try_lock() {
        l.sum_sq += sum_sq;
        l.n += samples.len() as u64;
        l.peak = l.peak.max(peak);
    }
    if let Ok(mut z) = ZERO_SINCE.try_lock() {
        if peak != 0.0 {
            *z = None;
        } else if z.is_none() {
            *z = Some(Instant::now());
        }
    }
}

/// Device the capture stream was actually opened on: (name, loopback of an output device).
pub fn opened_capture_device() -> Option<(String, bool)> {
    OPENED_DEVICE.lock().ok().and_then(|d| d.clone())
}

/// Called by the audio service with the device it really opened (after name lookup and any
/// fallback). During a voice call the capture environment of that device is logged.
pub fn on_capture_device_opened(name: String, loopback: bool, voice_call: bool) {
    if let Ok(mut d) = OPENED_DEVICE.lock() {
        *d = Some((name, loopback));
    }
    #[cfg(windows)]
    if voice_call {
        crate::unitech_audio_env::log_capture_environment("captura aberta para a chamada de voz");
    }
    #[cfg(not(windows))]
    let _ = voice_call;
}

/// Start of a voice call: forget earlier silence (e.g. a silent loopback before the call).
pub fn reset_capture_silence() {
    if let Ok(mut z) = ZERO_SINCE.lock() {
        *z = None;
    }
    SILENCE_NOTIFIED.store(false, Ordering::Relaxed);
}

/// `true` once per voice call when the capture device has delivered nothing but exact zeros for
/// at least `min`. RustDesk's noise gate stops sending after ~8 s of zeros, so without this the
/// other side just hears nothing.
pub fn take_capture_digital_silence(min: Duration) -> bool {
    let silent = match ZERO_SINCE.lock() {
        Ok(z) => z.map_or(false, |t| t.elapsed() >= min),
        Err(_) => false,
    };
    silent && !SILENCE_NOTIFIED.swap(true, Ordering::Relaxed)
}

/// Called once per captured packet on the encoder thread (also for silence that the noise gate
/// does not encode), so capture statistics are reported even when nothing is sent.
pub fn tick() {
    maybe_report();
}

/// One Opus packet produced by the audio service and handed to its subscribers.
pub fn on_encoded() {
    ENCODED.fetch_add(1, Ordering::Relaxed);
}

/// One voice packet forwarded by the controller (technician) to the remote peer.
pub fn on_voice_tx() {
    VOICE_TX.fetch_add(1, Ordering::Relaxed);
    maybe_report();
}

/// One audio packet received from the peer.
pub fn on_received() {
    RECEIVED.fetch_add(1, Ordering::Relaxed);
    maybe_report();
}

/// Samples decoded from a received packet.
pub fn on_decoded(samples: usize) {
    DECODED.fetch_add(samples as u64, Ordering::Relaxed);
}

/// A received packet discarded because the output stream was not started/ready.
pub fn on_dropped_not_ready() {
    DROPPED_NOT_READY.fetch_add(1, Ordering::Relaxed);
    maybe_report();
}

/// One output device callback: `pcm` samples came from the peer, `silence` were filled in.
/// Runs on the device's real-time callback: atomics only, no logging.
pub fn on_output(pcm: usize, silence: usize) {
    OUT_CALLBACKS.fetch_add(1, Ordering::Relaxed);
    OUT_PCM.fetch_add(pcm as u64, Ordering::Relaxed);
    OUT_SILENCE.fetch_add(silence as u64, Ordering::Relaxed);
}

pub fn on_error() {
    ERRORS.fetch_add(1, Ordering::Relaxed);
}

/// Opening/recreating the capture stream failed. Records whether Windows denied access.
pub fn on_capture_open_error(err: &str) {
    ERRORS.fetch_add(1, Ordering::Relaxed);
    if is_access_denied(err) {
        CAPTURE_ACCESS_DENIED.store(true, Ordering::Relaxed);
    }
}

/// `true` once after a capture-open failure caused by denied access; resets the flag.
pub fn take_capture_access_denied() -> bool {
    CAPTURE_ACCESS_DENIED.swap(false, Ordering::Relaxed)
}

fn is_access_denied(err: &str) -> bool {
    // E_ACCESSDENIED from WASAPI (cpal reports the HRESULT text and code).
    err.contains("0x80070005") || err.to_ascii_lowercase().contains("access is denied")
}

fn db(v: f64) -> f64 {
    if v <= 1e-9 {
        -120.0
    } else {
        20.0 * v.log10()
    }
}

fn maybe_report() {
    let Ok(mut last) = LAST_REPORT.try_lock() else {
        return;
    };
    let now = Instant::now();
    match *last {
        Some(t) if now.duration_since(t) < REPORT_INTERVAL => return,
        _ => *last = Some(now),
    }
    drop(last);
    let (lvl, peak) = match LEVEL.lock() {
        Ok(mut l) => {
            let rms = if l.n > 0 {
                (l.sum_sq / l.n as f64).sqrt()
            } else {
                0.0
            };
            let peak = l.peak as f64;
            *l = Level::default();
            (db(rms), db(peak))
        }
        Err(_) => (-120.0, -120.0),
    };
    let take = |c: &AtomicU64| c.swap(0, Ordering::Relaxed);
    log::info!(
        "[audio-diag] cap={} lvl={:.1}dBFS peak={:.1}dBFS enc={} tx_voice={} rx={} dec={} drop_not_ready={} out_cb={} out_pcm={} out_silence={} err={}",
        take(&CAPTURED),
        lvl,
        peak,
        take(&ENCODED),
        take(&VOICE_TX),
        take(&RECEIVED),
        take(&DECODED),
        take(&DROPPED_NOT_READY),
        take(&OUT_CALLBACKS),
        take(&OUT_PCM),
        take(&OUT_SILENCE),
        take(&ERRORS),
    );
}

#[cfg(test)]
mod tests {
    #[test]
    fn access_denied_is_detected_once() {
        let _ = super::take_capture_access_denied();
        super::on_capture_open_error(
            "A backend-specific error has occurred: Access is denied. (0x80070005)",
        );
        assert!(super::take_capture_access_denied());
        assert!(!super::take_capture_access_denied());
        super::on_capture_open_error("Failed to get default input device");
        assert!(!super::take_capture_access_denied());
    }

    use super::*;

    #[test]
    fn digital_silence_is_reported_once_per_call() {
        reset_capture_silence();
        on_capture(&[0.0; 480]);
        std::thread::sleep(Duration::from_millis(30));
        on_capture(&[0.0; 480]);
        assert!(take_capture_digital_silence(Duration::from_millis(20)));
        assert!(!take_capture_digital_silence(Duration::from_millis(20)));
        reset_capture_silence();
        on_capture(&[0.0; 480]);
        std::thread::sleep(Duration::from_millis(30));
        on_capture(&[0.001; 480]);
        assert!(!take_capture_digital_silence(Duration::from_millis(20)));
    }

    #[test]
    fn level_in_dbfs() {
        assert!((db(1.0) - 0.0).abs() < 1e-9);
        assert!((db(0.1) + 20.0).abs() < 1e-9);
        assert_eq!(db(0.0), -120.0);
    }
}
