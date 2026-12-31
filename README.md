# vda-zig

<p align="center">
    <em>A library for the Windows virtual desktop API.</em>
</p>

<p align="center">
    <a href="build.zig.zon"><img alt="zig" src="https://img.shields.io/badge/zig-0.17.1%2B-blue.svg?style=flat-square"></a>
    <a href="docs/internals.md"><img alt="platform" src="https://img.shields.io/badge/platform-windows%2011-blue.svg?style=flat-square"></a>
    <a href="LICENSE"><img alt="license" src="https://img.shields.io/badge/license-MIT-blue.svg?style=flat-square"></a>
</p>

<p align="center">
    <a href="examples"><strong>Examples</strong></a>
    &middot;
    <a href="docs/internals.md"><strong>Internals</strong></a>
</p>

<br>

vda-zig can create, switch, rename and reorder virtual desktops, and it can move or pin windows. Changes to the desktops are reported as notifications. Windows only exposes virtual desktops through undocumented COM interfaces, and the interfaces change between builds. The [internals](docs/internals.md) page documents them for build 26100 of Windows 11.
