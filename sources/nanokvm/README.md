# NanoKVM Lite and Full

[Package versions, sizes and SHA-256 checksums](../../publications/nanokvm-2027-01-02.json) for `stable/nanokvm` on riscv64.

| Package | Matching sources |
| --- | --- |
| Kernel #1524 and #1523 | [Kernel changes and build instructions](nano-source-1524-rc20.tar.xz) and [Linux 6.18.60](https://the-ab.github.io/deb/sources/nanokvm/linux-6.18.60.tar.xz) |
| Console RC 20 and RC 19, capture 1522-1 and 1521-1 | [Shared source archive](nano-source-1524-rc20.tar.xz) |
| Platform 1466-7+doc1 and 1466-6+doc1 | [Platform sources](https://the-ab.github.io/deb/sources/nanokvm/nano-source-1517-rc12.tar.xz) |

The platform packages have not changed since RC 12. Use `previous-services/` in that archive for 1466-6+doc1. The current source archive also includes 1466-7+doc1.

For installation, follow the [APT instructions](../../README.md#nanokvm-lite-and-full) using the [Deb822 source](nanokvm-public.sources) and [APT preferences](nanokvm-public.pref).

Older downloads and license notices remain available at their original [APT site](https://the-ab.github.io/deb/) paths. See the [archived files](https://github.com/the-ab/deb/tree/8eeda74351eaccb1c2208001e650a1c0d33d3020/sources/nanokvm) and [publication records](../../publications/). Each unchanged archive keeps its original name and checksum across releases.
