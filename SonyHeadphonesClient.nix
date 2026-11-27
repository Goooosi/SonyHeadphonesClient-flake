{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  ninja,
  git,
  pkg-config,
  sdl3,
  dbus,
  fontconfig,
  bluez,
  libGL,
  libdrm,
  libgbm,
  wayland,
  libxkbcommon,
  libdecor,
  libX11,
  libXext,
  libXcursor,
  libXi,
  libXrandr,
  makeWrapper,
  copyDesktopItems,
  makeDesktopItem,
  applyPatches,
}:
let

  src = fetchFromGitHub {
    owner = "mos9527";
    repo = "SonyHeadphonesClient";
    rev = "17c7cd51e70740782828dd5c3d1432a9b3364684";
    hash = "sha256-OTm5SOWBvL98ltudyVVI9ctXI3ZO8ZQiHiYs5pyUZyo=";
  };
  fmt = fetchFromGitHub {
    owner = "fmtlib";
    repo = "fmt";
    rev = "12.1.0";
    hash = "sha256-ZmI1Dv0ZabPlxa02OpERI47jp7zFfjpeWCy1WyuPYZ0=";
  };
  # Required patch defined in the CMakeList
  sdl3-src = applyPatches {
    src = fetchFromGitHub {
      owner = "libsdl-org";
      repo = "SDL";
      tag = "release-3.2.26";
      hash = "sha256-edcub/zeho4mB3tItp+PSD5l+H6jUPm3seiBP6ppT0k="; 
    };
    patches = [ "${src}/contrib/SDL-disable-dynapi.patch" ];
  };

  imgui = fetchFromGitHub {
    owner = "ocornut";
    repo = "imgui";
    rev = "v1.92.7";
    hash = "sha256-wHJliNAMMLpfy2R3weHIPOtaJiZMPxk2S/n7uJPLvzM=";
  };
  
  runtimeLibs = [
    libGL
    libdrm
    libgbm
    wayland
    libxkbcommon
    libdecor
    libX11
    libXext
    libXcursor
    libXi
    libXrandr
  ] ++ sdl3.buildInputs;
in
stdenv.mkDerivation {
  pname = "SonyHeadphonesClient";
  version = "unstable-2026-11-16";
  inherit src;

  nativeBuildInputs = [
    cmake
    ninja
    git
    pkg-config
    makeWrapper
    copyDesktopItems
  ] ++ sdl3.nativeBuildInputs;

  buildInputs = [ dbus fontconfig bluez ] ++ sdl3.buildInputs;
  # Forces CMake to use the src pkgs defined
  cmakeFlags = [
    "-DFETCHCONTENT_TRY_FIND_PACKAGE_MODE=ALWAYS"
    "-DFETCHCONTENT_FULLY_DISCONNECTED=ON"
    "-DFETCHCONTENT_SOURCE_DIR_FMT=${fmt}"
    "-DFETCHCONTENT_SOURCE_DIR_SDL3=${sdl3-src}"
    "-DFETCHCONTENT_SOURCE_DIR_IMGUI=${imgui}"
    "-DMDR_BUILD_TESTING=OFF"
    "-DMDR_BUILD_SHARED=OFF"
  ];

  ninjaFlags = [ "SonyHeadphonesClient" ];

  installPhase = ''
    runHook preInstall
    install -Dm755 client/SonyHeadphonesClient $out/bin/SonyHeadphonesClient
    runHook postInstall
  '';

  postFixup = ''
    wrapProgram $out/bin/SonyHeadphonesClient \
      --prefix LD_LIBRARY_PATH : /run/opengl-driver/lib:${lib.makeLibraryPath runtimeLibs}
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "SonyHeadphonesClient";
      desktopName = "Sony Headphones Client";
      comment = "Control Sony headphones over Bluetooth";
      exec = "SonyHeadphonesClient";
      categories = [ "Audio" "Settings" ];
      terminal = false;
    })
  ];

  meta = {
    description = "Unofficial client for Sony headphones";
    homepage = "https://github.com/mos9527/SonyHeadphonesClient";
    mainProgram = "SonyHeadphonesClient";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
}
