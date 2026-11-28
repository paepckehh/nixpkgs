{
  lib,
  buildGoModule,
  fetchFromGitHub,
  nix-update-script,
}:

buildGoModule (finalAttrs: {
  pname = "jetkvm";
  version = "0.5.8";
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "jetkvm";
    repo = "kvm";
    tag = "release/${finalAttrs.version}";
    hash = "sha256-avyrgcSrN5tKpaWumPFYDksk6/rfNFZC1osAvlk0cW0=";
  };

  vendorHash = "sha256-XUnB6CMDgqt8shSZo8iWjwDsME/O0VM+XbHr9CR5gxg=";

  ldflags = [ "-s" ];

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "JetKVM - Control any computer remotely";
    homepage = "https://github.com/jetkvm/kvm";
    changelog = "https://github.com/jetkvm/kvm/releases/tag/${finalAttrs.src.tag}";
    license = lib.licenses.gpl2Only;
    maintainers = with lib.maintainers; [ paepcke ];
    mainProgram = "jetkvm";
  };
})
