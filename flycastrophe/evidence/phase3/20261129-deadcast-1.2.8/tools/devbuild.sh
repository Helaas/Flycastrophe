#!/usr/bin/env bash
# devbuild.sh <worktree> <volume tag> <name>: non-PGO dev build, as CI, plus link map
set -euo pipefail
SRC=$1; VOL=$2; NAME=$3; BENCH=/Volumes/Storage/UMRK/tmp/dc-core-bench; OUT=$BENCH/build/$NAME; mkdir -p $OUT $BENCH/out
docker run --rm -v "$SRC":/src:ro -v "$OUT":/out -v fcr-$VOL-src:/tmp/src -v fcr-$VOL-build:/tmp/build -e EXTRA="${EXTRA:-}" \
 ghcr.io/utility-muffin-research-kitchen/mlp1-toolchain@sha256:66aac16fb8b07e663c9b4d66970f272df195a6eba98dfad8286eabbaa617faf9 bash -euc '
 . /opt/mlp1-toolchain/umrk/mlp1-build-flags.env; TC=/opt/mlp1-toolchain/bin/$CROSS_TRIPLE
 cd /src; tar --exclude=./.git -cf - . | tar -C /tmp/src -xf -
 [ -f /tmp/build/build.ninja ] || CC=$TC-gcc CXX=$TC-g++ CFLAGS="$UMRK_MLP1_PROFILE_CFLAGS $EXTRA" CXXFLAGS="$UMRK_MLP1_PROFILE_CXXFLAGS $EXTRA" LDFLAGS="$UMRK_MLP1_PROFILE_LDFLAGS -Wl,-Map=/tmp/build/link.map" cmake -S /tmp/src -B /tmp/build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_POSITION_INDEPENDENT_CODE=TRUE -DLIBRETRO=ON -DFLYCASTROPHE=ON -DUSE_GLES=ON -DUSE_VULKAN=OFF -DUSE_OPENMP=OFF -DUSE_HOST_LIBZIP=OFF -DCMAKE_INTERPROCEDURAL_OPTIMIZATION=ON -DCMAKE_SYSTEM_NAME=Linux -DCMAKE_SYSTEM_PROCESSOR=aarch64 -DCMAKE_SYSROOT=$SYSROOT -DCMAKE_FIND_ROOT_PATH_MODE_PROGRAM=NEVER >/tmp/c.log 2>&1 || { tail -20 /tmp/c.log; exit 1; }
 ninja -C /tmp/build flycast_libretro >/tmp/n.log 2>&1 || { grep -n error -A5 /tmp/n.log | head -40; exit 1; }
 cp /tmp/build/flycastrophe_libretro.so /tmp/build/link.map /out/; $TC-strip --strip-unneeded /out/flycastrophe_libretro.so'
cp $OUT/flycastrophe_libretro.so $BENCH/out/fcr-${NAME}_libretro.so; shasum -a 256 $BENCH/out/fcr-${NAME}_libretro.so
