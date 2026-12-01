# Android 17 (LineageOS 24.0) — in progress

What's known so far:
- LineageOS has a `lineage-24.0` branch, and a TrebleDroid `android-17.0` device tree exists. A community LineageOS 24 GSI already runs on other (newer-kernel) phones.
- The Android 16 extras used here stop at `lineage-23.2`: the LineageOS GSI patch set and the 4.19 BPF patches both need porting to Android 17.
- To check: whether Android 17's ART still falls back cleanly without `userfaultfd`, and which EROFS features its images use (the 4.19 backport lacks ztailpacking, fragments and dedupe; a self-built image can avoid them).

Scripts will go in `gsi/android-17/` as they're tested.
