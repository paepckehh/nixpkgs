{
  lib,
  rustPlatform,
  fetchFromGitHub,
  nix-update-script,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "rustpbx";
  version = "0.5.0";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "restsend";
    repo = "rustpbx";
    tag = finalAttrs.version;
    hash = "sha256-Cp74ix7tIckeRaKm2GoJXxaTtmdaanTWh3mMj368peU=";
  };

  cargoHash = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "A PBX written by rust";
    homepage = "https://github.com/restsend/rustpbx";
    changelog = "https://github.com/restsend/rustpbx/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ ];
    mainProgram = "rustpbx";
  };
})
