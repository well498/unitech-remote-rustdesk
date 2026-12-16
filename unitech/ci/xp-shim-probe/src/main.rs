use windows::Win32::{Foundation::HANDLE, System::Pipes::GetNamedPipeClientProcessId, UI::Shell::SHCreateMemStream};

fn main() {
    let mut pid = 0u32;
    let result = unsafe { GetNamedPipeClientProcessId(HANDLE(std::ptr::null_mut()), &mut pid) };
    let stream = unsafe { SHCreateMemStream(None) };
    println!("{:?} {} {}", result.is_ok(), pid, stream.is_some());
}
