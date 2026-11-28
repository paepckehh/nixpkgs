{
  lib,
  rustPlatform,
  fetchFromGitHub,
  pkg-config,
  libxkbcommon,
  openssl,
  zlib,
  zstd,
  stdenv,
  alsa-lib,
  wayland,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "ironrdp-viewer";
  version = "0.15.0";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "Devolutions";
    repo = "IronRDP";
    tag = "ironrdp-v${finalAttrs.version}";
    hash = "sha256-+3DOGXcRt4uW6QEktdYDPcWUvnJHB5dD2YnlcbE/SpY=";
  };

  cargoHash = "sha256-JEpREWxkeMlghzHpP+j+bTtAOHOEe/r4dy40B4sbMaw=";

  nativeBuildInputs = [
    pkg-config
  ];

  buildInputs = [
    libxkbcommon
    openssl
    zlib
    zstd
  ]
  ++ lib.optionals stdenv.isLinux [
    alsa-lib
    wayland
  ];

  env = {
    ZSTD_SYS_USE_PKG_CONFIG = true;
  };

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Rust implementation of the Microsoft Remote Desktop Protocol (RDP";
    homepage = "https://github.com/Devolutions/IronRDP";
    license = with lib.licenses; [
      asl20
      mit
    ];
    maintainers = with lib.maintainers; [ ];
    mainProgram = "ironrdp-viewer";
  };
})
