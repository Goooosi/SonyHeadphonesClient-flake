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

  sources = builtins.fromJSON (builtins.readFile ./sources.json);
  fetch = s: fetchFromGitHub {
    inherit (s) owner repo hash;
    rev = s.ref;
  };

  src = fetch sources.shc;
  fmt-src = fetch sources.fmt;
  imgui-src = fetch sources.imgui;
  sdl3-src = applyPatches {
    src = fetch sources.sdl3;
    patches = [ "${src}/contrib/SDL-disable-dynapi.patch" ];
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
  version = sources.shc.version;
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
    "-DFETCHCONTENT_SOURCE_DIR_FMT=${fmt-src}"
    "-DFETCHCONTENT_SOURCE_DIR_SDL3=${sdl3-src}"
    "-DFETCHCONTENT_SOURCE_DIR_IMGUI=${imgui-src}"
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
