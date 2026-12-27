"""Adds the GDI+ side-by-side dependency to the program manifest (Windows XP engine build only)."""
import sys

DEPENDENCY = """  <dependency>
      <dependentAssembly>
          <assemblyIdentity
              type="win32"
              name="Microsoft.Windows.GdiPlus"
              version="1.0.0.0"
              processorArchitecture="x86"
              publicKeyToken="6595b64144ccf1df"
              language="*"
          />
      </dependentAssembly>
  </dependency>
"""

path = sys.argv[1]
text = open(path, encoding="utf-8").read()
if "Microsoft.Windows.GdiPlus" not in text:
    if "</assembly>" not in text:
        sys.exit("manifest has no </assembly>")
    text = text.replace("</assembly>", DEPENDENCY + "</assembly>")
    open(path, "w", encoding="utf-8", newline="\n").write(text)
print(text)
