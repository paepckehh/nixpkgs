{ lib
, stdenv
, fetchFromGitHub
, nodejs_24
, fetchPnpmDeps
, pnpmConfigHook
, makeWrapper
}:

stdenv.mkDerivation rec {
  pname = "open-design";
  version = "0.27.0"; 

  src = fetchFromGitHub {
    owner = "nexu-io";
    repo = "open-design";
    rev = "open-design-v${version}";
    hash = "sha256-KmfgKCKkikoLr3TA/rW9tLAA9YII17AjYZdCx2E9IMw="; # Update this with your actual source hash
  };

  nativeBuildInputs = [
    nodejs_24
    pnpmConfigHook  
    makeWrapper
  ];

  pnpmDeps = fetchPnpmDeps {
    inherit pname version src;
    fetcherVersion = 5;
    hash = "sha256-AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA="; 

    # Fix: Rewritten to use standard string concatenation to completely avoid `${` conflict with Nix
    prePnpmInstall = ''
      if [ -f package.json ]; then
        echo "Appending package.json pnpm overrides to pnpm-workspace.yaml for pnpm v12 compatibility..."
        
        touch pnpm-workspace.yaml
        
        ${nodejs_24}/bin/node -e '
          const fs = require("fs");
          if (fs.existsSync("package.json")) {
            const pkg = JSON.parse(fs.readFileSync("package.json", "utf8"));
            if (pkg.pnpm && pkg.pnpm.overrides) {
              let workspace = fs.existsSync("pnpm-workspace.yaml") ? fs.readFileSync("pnpm-workspace.yaml", "utf8") : "";
              workspace += "\noverrides:\n" + Object.entries(pkg.pnpm.overrides)
                .map(([k, v]) => "  \"" + k + "\": \"" + v + "\"").join("\n") + "\n";
              fs.writeFileSync("pnpm-workspace.yaml", workspace);
              console.log("Successfully migrated overrides to pnpm-workspace.yaml");
            }
          }
        '
      fi
    '';
  };

  buildPhase = ''
    runHook preBuild
    pnpm build
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    mkdir -p $out/libexec/open-design $out/bin
    cp -r . $out/libexec/open-design/

    makeWrapper ${nodejs_24}/bin/node $out/bin/open-design \
      --add-flags "$out/libexec/open-design/apps/daemon/dist/index.js" \
      --set NODE_ENV production
    runHook postInstall
  '';

  meta = with lib; {
    description = "The 1st Collaborative AI Design Agent Workspace";
    homepage = "https://github.com";
    license = licenses.asl20;
    maintainers = [ ]; # Fixed: Corrected empty list syntax
    platforms = platforms.linux ++ platforms.darwin;
  };
}

