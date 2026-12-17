# libmariadb external build

This formula builds MariaDB Connector/C 3.4.12 from the [official source archive](https://archive.mariadb.org/connector-c-3.4.12/mariadb-connector-c-3.4.12-src.tar.gz). It verifies the SHA-256 recorded in `CMakeLists.txt`.

From an MSVC developer command prompt with CMake 3.24 or later and Ninja on PATH:

```powershell
cmake --preset windows-release
cmake --build --preset windows-release
```

Use `windows-debug` for a Debug SDK. The client uses Windows Schannel and links authentication plugins into the DLL.

The formula stages `libmariadb.dll`, `libmariadb.lib`, the Debug PDB, and headers under `include/mariadb` in the selected Windows storage profile. The imported CMake target is `MariaDB::Client`.

These presets target modern Windows and MSVC.