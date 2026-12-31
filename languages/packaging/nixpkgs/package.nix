{
  lib,
  stdenv,
  fetchFromGitHub,
  nix-update-script,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "kanti-tts";
  version = "1.0.1";

  src = fetchFromGitHub {
    owner = "kantiai";
    repo = "kanti-tts";
    tag = "v${finalAttrs.version}";
    hash = "sha256-T2w3/nQ8siFNOHWaDkUG1gBSzK9dqxgYdJcG/fp6eTo=";
  };

  strictDeps = true;
  __structuredAttrs = true;

  enableParallelBuilding = true;
  buildFlags = [ "kanti" ];

  doCheck = true;
  checkTarget = "test";

  installPhase = ''
    runHook preInstall
    install -Dm755 kanti -t $out/bin
    install -Dm644 LICENSE NOTICE CMUDICT-LICENSE -t $out/share/doc/kanti-tts
    runHook postInstall
  '';

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "Small English text to speech engine that works offline, with the voice included";
    homepage = "https://github.com/kantiai/kanti-tts";
    changelog = "https://github.com/kantiai/kanti-tts/releases/tag/v${finalAttrs.version}";
    license = lib.licenses.asl20;
    maintainers = with lib.maintainers; [ ];
    mainProgram = "kanti";
    platforms = lib.platforms.unix;
  };
})
