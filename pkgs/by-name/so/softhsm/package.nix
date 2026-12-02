{
  lib,
  stdenv,
  fetchFromGitHub,
  fetchpatch,
  openssl,
  sqlite,
  autoreconfHook,
  cppunit,
  pkg-config,
}:

stdenv.mkDerivation (finalAttrs: {

  pname = "softhsm";
  version = "2.7.0";

  src = fetchFromGitHub {
    owner = "softhsm";
    repo = "SoftHSMv2";
    rev = "${finalAttrs.version}";
    hash = "sha256-gwqdgGCVPQwPkE6gFlZxZdk6Ln/qZn3CmMfbcLm9p04=";
  };

  patches = [
    # Check key type in C_SignInit/C_VerifyInit to prevent crash
    # https://github.com/softhsm/SoftHSMv2/pull/854
    ./sign-verify-init-key-type.patch
    # Support multipart operation on hashed ECDSA
    # https://github.com/softhsm/SoftHSMv2/pull/857
    (fetchpatch {
      url = "https://github.com/softhsm/SoftHSMv2/commit/f59e8f47fbdc0cb14e63db30eae4fa0c2eac61ee.patch";
      excludes = [
        # Botan backend is not built
        "src/lib/crypto/BotanECDSA.*"
        # does not apply to 2.7.0, see multipart-hashed-ecdsa-openssl.patch
        "src/lib/crypto/OSSLECDSA.cpp"
      ];
      hash = "sha256-93Jq/Yyen4l3ReT3N6lfyBEqfSRtEAYgKR4dsQeg6d0=";
    })
    ./multipart-hashed-ecdsa-openssl.patch
    # Never destroy module-wide singletons via static teardown
    # https://github.com/softhsm/SoftHSMv2/pull/897
    (fetchpatch {
      url = "https://github.com/softhsm/SoftHSMv2/commit/9ad87341c94ffdf1364ecf27b715475e0d80b0dd.patch";
      hash = "sha256-K+oODk+QNR3egd3W2MsED/GfTi1JlaQInGKhQ2yqOSg=";
    })
    # C_UnwrapKey: set CKA_VALUE_LEN on the unwrapped secret key
    # https://github.com/softhsm/SoftHSMv2/pull/925
    (fetchpatch {
      url = "https://github.com/softhsm/SoftHSMv2/commit/e9f29f95de748e4d1624af5154ad1308563728da.patch";
      # test additions that depend on tests not in 2.7.0
      excludes = [ "src/lib/test/SymmetricAlgorithmTests.*" ];
      hash = "sha256-rpmi98XUbkyWuqjPuFFjgNR+9sXhqUpOGjDJ8OfHM9U=";
    })
  ];

  nativeBuildInputs = [
    autoreconfHook
  ];

  configureFlags = [
    "--with-crypto-backend=openssl"
    "--with-openssl=${lib.getDev openssl}"
    "--with-objectstore-backend-db"
    "--sysconfdir=$out/etc"
    "--localstatedir=$out/var"
    # The configure script checks for the sqlite3 command, but never uses it.
    # Provide an arbitrary executable file for cross scenarios.
    "ac_cv_path_SQLITE3=/"
  ];

  buildInputs = [
    openssl
    sqlite
  ];

  nativeCheckInputs = [ pkg-config ];

  checkInputs = [ cppunit ];

  # p11test links against libsofthsm2.so, which libtool builds as a bundle on darwin
  doCheck = !stdenv.hostPlatform.isDarwin;

  strictDeps = true;

  postInstall = "rm -rf $out/var";

  meta = {
    homepage = "https://www.softhsm.org/";
    description = "Cryptographic store accessible through a PKCS #11 interface";
    longDescription = "
      SoftHSM provides a software implementation of a generic
      cryptographic device with a PKCS#11 interface, which is of
      course especially useful in environments where a dedicated hardware
      implementation of such a device - for instance a Hardware
      Security Module (HSM) or smartcard - is not available.

      SoftHSM follows the OASIS PKCS#11 standard, meaning it should be
      able to work with many cryptographic products. SoftHSM is a
      programme of The Commons Conservancy.
    ";
    license = lib.licenses.bsd2;
    platforms = lib.platforms.unix;
  };
})
