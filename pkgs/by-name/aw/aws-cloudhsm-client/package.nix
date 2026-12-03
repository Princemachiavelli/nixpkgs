{
  lib,
  stdenv,
  fetchurl,
  dpkg,
  autoPatchelfHook,
  versionCheckHook,
}:

let
  # Ubuntu 26.04 packages; the OpenSSL provider is only built for this release.
  hashes = {
    x86_64-linux = {
      cloudhsm-cli = "sha256-08kZ45RkVofnGZMZiKnarSgu8lPn+Q4a7liG7wT/HVI=";
      cloudhsm-dyn = "sha256-/huzl2YVSZm4sAgF5U88yjlXpxBBdZiDwf0hYGlFsvA=";
      cloudhsm-openssl-provider = "sha256-BqfW34ApZJQDfsE0GC3LQ2PT/PPCel4CapVApiO2xdg=";
      cloudhsm-pkcs11 = "sha256-G8RcodYvITOI98TobpBEgD6bBj1Mjq8gBXVXTeN0WzM=";
    };
    aarch64-linux = {
      cloudhsm-cli = "sha256-GsxZwZrDwBUwmMFyFZfLZpMPkF5weCfMzXdYV/eOH5U=";
      cloudhsm-dyn = "sha256-to0rVe9S31+0YPcjS5mwMda6pGil3WLnIpHnu41eceY=";
      cloudhsm-openssl-provider = "sha256-vQH3KhBwX/TBzjabAs1fO8JL325DPtIVqyWSzSq7WG8=";
      cloudhsm-pkcs11 = "sha256-OUxud0pA59IB3kBN3nzXM8iVMgEz81geTSXk8pVg/qE=";
    };
  };

  arch =
    {
      x86_64-linux = "amd64";
      aarch64-linux = "arm64";
    }
    .${stdenv.hostPlatform.system} or (throw "Unsupported system: ${stdenv.hostPlatform.system}");
in
stdenv.mkDerivation (finalAttrs: {
  pname = "aws-cloudhsm-client";
  version = "5.18.1";

  strictDeps = true;
  __structuredAttrs = true;

  srcs = lib.mapAttrsToList (
    name: hash:
    fetchurl {
      url = "https://s3.amazonaws.com/cloudhsmv2-software/CloudHsmClient/Resolute/${name}_${finalAttrs.version}-1_u26.04_${arch}.deb";
      inherit hash;
    }
  ) hashes.${stdenv.hostPlatform.system};

  nativeBuildInputs = [
    dpkg
    autoPatchelfHook
  ];

  buildInputs = [ (lib.getLib stdenv.cc.cc) ];

  unpackCmd = "dpkg-deb -x $curSrc .";

  sourceRoot = ".";

  installPhase = ''
    runHook preInstall

    mkdir -p $out/share/doc/aws-cloudhsm-client $out/lib/engines-3 $out/lib/ossl-modules
    cp -r opt/cloudhsm/{bin,etc,include,lib} $out/
    cp opt/cloudhsm/doc/cli/LICENSE.txt $out/share/doc/aws-cloudhsm-client/
    ln -s ../libcloudhsm_openssl_engine.so $out/lib/engines-3/cloudhsm.so
    ln -s ../libcloudhsm_openssl_provider.so $out/lib/ossl-modules/cloudhsm.so

    runHook postInstall
  '';

  doInstallCheck = true;
  nativeInstallCheckInputs = [ versionCheckHook ];

  meta = {
    description = "AWS CloudHSM Client SDK 5: PKCS #11 library, OpenSSL engine and provider, and CloudHSM CLI";
    homepage = "https://docs.aws.amazon.com/cloudhsm/latest/userguide/client-history.html";
    license = lib.licenses.unfree;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
    maintainers = with lib.maintainers; [ princemachiavelli ];
    platforms = lib.attrNames hashes;
    mainProgram = "cloudhsm-cli";
  };
})
