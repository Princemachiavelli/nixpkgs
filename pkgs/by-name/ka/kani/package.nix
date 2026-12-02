{
  lib,
  stdenv,
  rustPlatform,
  fetchFromGitHub,
  symlinkJoin,
  linkFarm,
  rustc,
  cargo,
  makeWrapper,
  cbmc,
  kissat,
  versionCheckHook,
  callPackage,
}:

let
  # Kani's `charon` submodule: only used by the `llbc` feature, which is off, but it is a workspace
  # member, so cargo reads its manifest.
  charon = fetchFromGitHub {
    owner = "AeneasVerif";
    repo = "charon";
    rev = "b250680abd40ff1aaa07081d0497dc2755ed112e";
    hash = "sha256-J/of5Bdj3fUFud7XPxVZXNtdUx1rMDiqS8fsptQVfQg=";
  };

  # What Kani's release bundle calls `toolchain/`: the rustc whose librustc_driver kani-compiler
  # links, its cargo, and the standard library sources that Kani recompiles with `-Z build-std`.
  toolchain = symlinkJoin {
    name = "kani-rust-toolchain-${rustc.version}";
    paths = [
      rustc.unwrapped
      cargo
    ];
    postBuild = ''
      mkdir -p $out/lib/rustlib/src/rust
      ln -s ${rustPlatform.rustLibSrc} $out/lib/rustlib/src/rust/library
    '';
  };
in
rustPlatform.buildRustPackage (finalAttrs: {
  pname = "kani";
  # kani-compiler uses rustc's internal APIs and only builds against the nightly upstream pins in
  # rust-toolchain.toml, or a rustc branched close enough to it. Check that it still builds
  # whenever rustc is updated, and only update Kani to a release whose nightly matches rustc.
  version = "0.68.0";

  src = fetchFromGitHub {
    owner = "model-checking";
    repo = "kani";
    tag = "kani-${finalAttrs.version}";
    hash = "sha256-6BT2BGgrkeZ5yoLj6ra01kECqbGVJfbkoch1ns7HXH0=";
  };

  postUnpack = ''
    rmdir $sourceRoot/charon
    cp -r --no-preserve=mode ${charon} $sourceRoot/charon
  '';

  # kani-compiler takes its sysroot from the librustc_driver it loads, which has no standard
  # library sources; cargo looks for them in the host sysroot for `-Z build-std`.
  postPatch = ''
    substituteInPlace tools/build-kani/src/sysroot.rs \
      --replace-fail '"host.rustflags=[\"--cfg=kani\", \"--cfg=kani_sysroot\"]"' \
        '"host.rustflags=[\"--cfg=kani\", \"--cfg=kani_sysroot\", \"--sysroot=${toolchain}\"]"'
  '';

  # Kani's dependencies, plus those of the standard library, which Kani rebuilds.
  cargoDeps = symlinkJoin {
    name = "kani-${finalAttrs.version}-vendor";
    paths = [
      (rustPlatform.fetchCargoVendor {
        inherit (finalAttrs) pname version src;
        hash = "sha256-kxUIQcpbMXOI4AWFpPKAyfpDuOepTCHV1DyHu8CD79w=";
      })
    ];
    postBuild = ''
      cp -rsn ${rustPlatform.rustVendorSrc}/* $out/source-registry-0/
    '';
  };

  nativeBuildInputs = [ makeWrapper ];

  # librustc_driver links the shared LLVM, as in clippy.
  buildInputs = [ rustc.llvm ];

  env = {
    # kani-compiler is a rustc driver (`#![feature(rustc_private)]`), and Kani builds its
    # libraries with `-Z build-std`.
    RUSTC_BOOTSTRAP = 1;
    # kani-compiler's build script adds $RUSTUP_HOME/toolchains/$RUSTUP_TOOLCHAIN/lib to its rpath.
    RUSTUP_HOME = linkFarm "kani-rustup-home" { "toolchains/${rustc.version}" = toolchain; };
    RUSTUP_TOOLCHAIN = rustc.version;
  };

  # Builds kani-driver and kani-compiler, then Kani's libraries and std with kani-compiler.
  buildPhase = ''
    runHook preBuild
    cargo build-dev --release
    runHook postBuild
  '';

  # Kani's test suites need its test submodules and compiletest harness.
  doCheck = false;

  # Laid out as Kani's release bundle, which kani-driver expects next to its own bin/.
  installPhase = ''
    runHook preInstall

    base=$out/libexec/kani-${finalAttrs.version}
    mkdir -p $base/bin $base/library $out/bin
    cp target/kani/bin/kani-driver target/kani/bin/kani-compiler $base/bin/
    cp -r target/kani/lib target/kani/playback target/kani/no_core $base/
    cp -r library/kani library/kani_macros library/std $base/library/
    printf %s $RUSTUP_TOOLCHAIN >$base/rust-toolchain-version
    ln -s ${toolchain} $base/toolchain

    # kani-driver picks its mode from the name it runs under. goto-cc preprocesses Kani's C
    # library with the C compiler.
    for name in kani cargo-kani; do
      makeWrapper $base/bin/kani-driver $out/bin/$name \
        --argv0 $name \
        --set RUSTC_BOOTSTRAP 1 \
        --prefix PATH : ${
          lib.makeBinPath [
            toolchain
            cbmc
            kissat
            stdenv.cc
          ]
        }
    done

    runHook postInstall
  '';

  # The rlibs in the sysroots carry rustc metadata, which stripping would remove.
  dontStrip = true;

  nativeInstallCheckInputs = [ versionCheckHook ];
  versionCheckProgram = "${placeholder "out"}/bin/kani";
  doInstallCheck = true;

  passthru.tests.proofs = callPackage ./tests.nix { kani = finalAttrs.finalPackage; };

  meta = {
    description = "Bit-precise model checker for Rust";
    homepage = "https://github.com/model-checking/kani";
    changelog = "https://github.com/model-checking/kani/releases/tag/${finalAttrs.src.tag}";
    license = with lib.licenses; [
      mit
      asl20
    ];
    maintainers = with lib.maintainers; [ princemachiavelli ];
    mainProgram = "cargo-kani";
    platforms = [ "x86_64-linux" ];
  };
})
