{
  lib,
  stdenv,
  fetchurl,
  openssl,
  autoPatchelfHook,
  fips ? false,
}:

stdenv.mkDerivation (finalAttrs: {
  pname = "kmsp11" + lib.optionalString fips "-fips";
  version = "1.9";

  strictDeps = true;
  __structuredAttrs = true;

  src = fetchurl {
    url = "https://github.com/GoogleCloudPlatform/kms-integrations/releases/download/pkcs11-v${finalAttrs.version}/libkmsp11-${finalAttrs.version}-linux-amd64${lib.optionalString fips "-fips"}.tar.gz";
    hash =
      if fips then
        "sha256-Lpeh7GlsPIzhyLkesyU0BmqYLTtcWPHtSuF0eywRnqg="
      else
        "sha256-U5f5ZQc81dHixD5RSPEC8xp8g1kC+X60HHycDxuHakA=";
  };

  nativeBuildInputs = [
    openssl
    autoPatchelfHook
  ];

  # Release signing key published in the user guide:
  # https://github.com/GoogleCloudPlatform/kms-integrations/blob/master/kmsp11/docs/user_guide.md
  preInstall = ''
    openssl dgst -sha384 -verify ${./release-signing-key.pem} \
      -signature libkmsp11.so.sig libkmsp11.so
  '';

  installPhase = ''
    runHook preInstall

    install -Dm555 libkmsp11.so -t $out/lib
    install -Dm444 kmsp11.h -t $out/include

    runHook postInstall
  '';

  meta = {
    description =
      "PKCS #11 library for Google Cloud KMS" + lib.optionalString fips " (FIPS build of BoringSSL)";
    homepage = "https://github.com/GoogleCloudPlatform/kms-integrations";
    changelog = "https://github.com/GoogleCloudPlatform/kms-integrations/blob/pkcs11-v${finalAttrs.version}/CHANGELOG.md";
    license = lib.licenses.asl20;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    maintainers = with lib.maintainers; [ princemachiavelli ];
    platforms = [ "x86_64-linux" ];
  };
})
