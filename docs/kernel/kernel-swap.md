# Put your own kernel into your own boot image

Keep your phone's boot image (ramdisk, Magisk, DTB, command line) and replace only the kernel inside it. This uses `magiskboot`, which ships with Magisk.

On the phone, with root:
```
adb push Image.gz /data/local/tmp/
adb shell
su
cd /data/local/tmp
dd if=/dev/block/by-name/boot$(getprop ro.boot.slot_suffix) of=boot.img
/data/adb/magisk/magiskboot unpack boot.img
gzip -dc Image.gz > kernel
/data/adb/magisk/magiskboot repack boot.img boot-new.img
exit
exit
adb pull /data/local/tmp/boot-new.img
```
- `unpack` prints the header version and `KERNEL_FMT`. `repack` compresses the new kernel back into the same format (`gzip` here), so you always hand it the **uncompressed** `Image`.
- If your phone has a separate `vendor_boot` with the DTB, it's untouched by this.
- Checked on tonga: repacking with the k1 kernel reproduced the flashed image **byte for byte**, so the procedure is deterministic.

## Testing it

If your bootloader supports RAM boot, try it first: `fastboot boot boot-new.img` (nothing is written).

Otherwise flash the ACTIVE slot and keep your backup ready:
```
adb reboot bootloader
fastboot flash boot_<ACTIVE> boot-new.img
fastboot reboot
```
If it bootloops: `fastboot flash boot_<ACTIVE> <backup>\boot_<ACTIVE>.img`.
