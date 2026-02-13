{ pkgs ? import <nixpkgs> { } }:

let
  inherit (pkgs)
    stdenv
  ;
  inherit (pkgs.lib)
    optional
    optionals
    makeSearchPath
  ;

  qt = pkgs.qt6Packages;
  tg_owt = pkgs.callPackage
    <nixpkgs/pkgs/applications/networking/instant-messengers/telegram/telegram-desktop/tg_owt.nix>
    { };

  tdlib_tde2e = pkgs.tdlib.override { tde2eOnly = true; };
  devOrOut = p: (p.dev or p);

in
pkgs.mkShell {
  name = "tdesktop-dev-shell";

  nativeBuildInputs =
    with pkgs; ([
      pkg-config
      cmake
      ninja
      python3

      git
      which
      perl
      ccache
    ]
    ++ optionals stdenv.hostPlatform.isLinux [
      clang
      gobject-introspection
    ]);

  buildInputs =
    (with pkgs; [
      (devOrOut qt.qtbase)
      (devOrOut qt.qtsvg)

      (devOrOut lz4)
      (devOrOut xxHash)

      (devOrOut ffmpeg_6)
      (devOrOut openalSoft)
      (devOrOut minizip)

      # header-only / dev-ish
      range-v3
      tl-expected
      microsoft-gsl
      ada

      (devOrOut boost)

      tg_owt
      tdlib_tde2e
      (optional stdenv.hostPlatform.isLinux protobuf)
    ]
    ++ optionals stdenv.hostPlatform.isLinux [
      (devOrOut protobuf)
      (devOrOut qt.qtwayland)
      (devOrOut kdePackages.kcoreaddons)
      (devOrOut hunspell)
      (devOrOut rnnoise)
    ]
    ++ optionals stdenv.hostPlatform.isDarwin [
      apple-sdk_15
      (devOrOut libicns)
    ]);

  CMAKE_PREFIX_PATH = makeSearchPath "lib/cmake" (map devOrOut (with pkgs; [
    qt.qtbase qt.qtsvg qt.qtwayland kdePackages.kcoreaddons
    ffmpeg_6 protobuf boost
  ]));

  # nixpkgs (Snap API ID/HASH)
  TDESKTOP_API_ID = "611335";
  TDESKTOP_API_HASH = "d524b414d21f4d37f08684c1df41ac9c";

  shellHook = ''
    set -e

    export CCACHE_DIR="$PWD/.ccache"
    mkdir -p "$CCACHE_DIR"

    echo
    echo "  Legend:"
    echo
    echo "  git submodule update --init --recursive"
    echo "  mkdir -p build && cd build"
    echo "  cmake -G Ninja .. \\"
    echo "    -DTDESKTOP_API_ID=$TDESKTOP_API_ID \\"
    echo "    -DTDESKTOP_API_HASH=$TDESKTOP_API_HASH \\"
    echo "    -DCMAKE_BUILD_TYPE=Release"
    echo "  ninja -j$(nproc)"
    echo
  '';
}

