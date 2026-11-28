{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  copyDesktopItems,
  gdk-pixbuf,
  glib,
  glib-networking,
  hidapi,
  libayatana-appindicator,
  libcbor,
  librsvg,
  libsoup_3,
  makeDesktopItem,
  nix-update-script,
  openssl,
  pcsclite,
  pkg-config,
  rustPlatform,
  udev,
  webkitgtk_4_1,
  wrapGAppsHook3,
  zlib,
}:

let
  # libfido2 pinned to 1.15.0 and patched with Token2's CCID-tunnel /
  # credentialManagement fixes; statically linked into the binaries so a
  # system libfido2 can never shadow it (upstream's documented build).
  token2-libfido2 = stdenv.mkDerivation (finalAttrs: {
    pname = "token2-libfido2";
    version = "1.15.0";

    src = fetchFromGitHub {
      owner = "Yubico";
      repo = "libfido2";
      tag = finalAttrs.version;
      hash = "sha256-NluGnAYCvRUWDoD7NUIxuLjK11rHEydUh00DSYSAFzY=";
    };

    # Upstream applies this with `git apply --ignore-whitespace`; keep the
    # same leniency since some hunks were authored against a worktree.
    postPatch = ''
      patch -p1 --batch --ignore-whitespace < ${./libfido2-token2.patch}
    '';

    nativeBuildInputs = [
      cmake
      pkg-config
    ];

    buildInputs = [
      libcbor
      openssl
      zlib
    ]
    ++ lib.optionals stdenv.hostPlatform.isLinux [
      pcsclite
      udev
    ]
    ++ lib.optionals stdenv.hostPlatform.isDarwin [ hidapi ];

    cmakeFlags = [
      "-DBUILD_TOOLS=OFF"
      "-DBUILD_EXAMPLES=OFF"
      "-DBUILD_MAN_PAGES=OFF"
      "-DUSE_PCSC=ON"
      "-DBUILD_STATIC_LIBS=ON"
      "-DBUILD_SHARED_LIBS=OFF"
      "-DCMAKE_INSTALL_LIBDIR=lib"
    ]
    ++ lib.optionals stdenv.hostPlatform.isLinux [ "-DNFC_LINUX=ON" ];

    # possible redefinition of _FORTIFY_SOURCE (same workaround as nixpkgs' libfido2)
    hardeningDisable = [ "fortify3" ];

    meta = {
      description = "libfido2 with Token2 CCID-tunnel patches (statically linked into fido2-manage)";
      homepage = "https://github.com/Yubico/libfido2";
      license = lib.licenses.bsd2;
      platforms = lib.platforms.unix;
    };
  });

  # The PIV library built from token2-piv-tool (SONAME libt2piv.so.2).
  # Upstream's Linux build only ever builds the t2piv_shared target.
  libt2piv = stdenv.mkDerivation (finalAttrs: {
    pname = "libt2piv";
    version = "2.7.3";

    src = fetchFromGitHub {
      owner = "token2";
      repo = "fido2-manage";
      tag = "0.2.2";
      hash = "sha256-TGNPXRoxP0J2WiaiVJmNzE1xtbbwNQq3NapoW+Iw8yE=";
    };

    sourceRoot = "${finalAttrs.src.name}/token2-piv-tool";

    nativeBuildInputs = [
      cmake
      pkg-config
    ];

    buildInputs = [
      openssl
      pcsclite
      zlib
    ];

    cmakeFlags = [
      "-DCMAKE_BUILD_TYPE=Release"
      "-DBUILD_ONLY_LIB=ON"
      "-DGENERATE_MAN_PAGES=OFF"
    ];

    buildFlags = [ "t2piv_shared" ];

    installPhase = ''
      runHook preInstall
      mkdir -p $out/lib
      cp -a lib/libt2piv.so* $out/lib/
      runHook postInstall
    '';

    meta = {
      description = "Token2 PIV library (libt2piv) from token2-piv-tool";
      homepage = "https://github.com/token2/fido2-manage";
      license = lib.licenses.bsd2;
      platforms = lib.platforms.linux;
    };
  });
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "fido2-manage";
  version = "0.2.2";
  __structuredAttrs = true;
  strictDeps = true;

  src = fetchFromGitHub {
    owner = "token2";
    repo = "fido2-manage";
    tag = finalAttrs.version;
    hash = "sha256-TGNPXRoxP0J2WiaiVJmNzE1xtbbwNQq3NapoW+Iw8yE=";
  };

  cargoRoot = "token2-piv-gui/src-tauri";
  buildAndTestSubdir = finalAttrs.cargoRoot;
  cargoLock.lockFile = ./Cargo.lock;

  env = {
    OPENSSL_NO_VENDOR = 1;
    T2PIV_LIB_DIR = "${libt2piv}/lib";
    FIDO2_LIB_DIR = "${token2-libfido2}/lib";
    FIDO2_LINK_STATIC = "1";
    FIDO2_LIB_NAME = "fido2";
  };

  # tauri.conf.json declares bundle resources "libs/*", which must match at
  # least one file or the build aborts
  preBuild = ''
    mkdir -p libs && touch libs/.keep
  '';

  doCheck = false;

  nativeBuildInputs = [
    pkg-config
    copyDesktopItems
  ]
  ++ lib.optionals stdenv.hostPlatform.isLinux [ wrapGAppsHook3 ];

  buildInputs = [
    libt2piv
    openssl
    pcsclite
    udev
    zlib
  ]
  ++ lib.optionals stdenv.hostPlatform.isLinux [
    gdk-pixbuf
    glib
    glib-networking
    libayatana-appindicator
    librsvg
    libsoup_3
    webkitgtk_4_1
  ];

  passthru = {
    inherit libt2piv token2-libfido2;
    updateScript = nix-update-script { };
  };

  desktopItems = [
    (makeDesktopItem {
      name = "token2-key-manager";
      desktopName = "Token2 Key Manager";
      comment = "Manage FIDO2 security keys, with PIV and OTP";
      exec = "token2-key-manager";
      icon = "token2-key-manager";
      categories = [
        "Utility"
        "Security"
      ];
    })
  ];

  postInstall = ''
    install -Dm644 ${finalAttrs.src}/token2-piv-gui/src-tauri/icons/icon.png \
      $out/share/icons/hicolor/256x256/apps/token2-key-manager.png
  '';

  meta = {
    description = "An open-source FIDO2 key management tool (additionally with a GUI and OTP and PIV features) under different platforms";
    homepage = "https://github.com/token2/fido2-manage";
    changelog = "https://github.com/token2/fido2-manage/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.bsd2;
    maintainers = [ ];
    mainProgram = "fido2-manage";
    platforms = lib.platforms.linux;
  };
})
