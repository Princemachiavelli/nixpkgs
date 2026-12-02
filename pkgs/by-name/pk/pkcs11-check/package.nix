{
  lib,
  python3Packages,
  fetchFromGitHub,
  versionCheckHook,
}:

python3Packages.buildPythonApplication (finalAttrs: {
  pname = "pkcs11-check";
  version = "0.3.2";
  pyproject = true;

  strictDeps = true;
  __structuredAttrs = true;

  src = fetchFromGitHub {
    owner = "mingulov";
    repo = "pkcs11-check";
    tag = "v${finalAttrs.version}";
    hash = "sha256-nZ7lmDzEFGgBup230E667N2ipphLz8tW45eNzFD+QWw=";
  };

  build-system = with python3Packages; [ hatchling ];

  dependencies = with python3Packages; [
    asn1crypto
    cryptography
    hypothesis
    psutil
    pydantic
    pydantic-settings
    pytest
    pytest-benchmark
    pytest-reportlog
    pytest-timeout
    pytest-xdist
    rich
    typer
  ];

  # The suite runs in `sys.executable -m pytest` subprocesses, which do not
  # see the site directories that the script wrapper adds.
  makeWrapperArgs = [
    "--prefix"
    "PYTHONPATH"
    ":"
    "${placeholder "out"}/${python3Packages.python.sitePackages}:${python3Packages.makePythonPath finalAttrs.passthru.dependencies}"
  ];

  nativeCheckInputs = with python3Packages; [
    pytestCheckHook
    pytest-xdist
    pyyaml
  ];

  enabledTestPaths = [ "tests" ];

  # The tests collect the suite by its paths under src/
  preCheck = ''
    export HOME=$(mktemp -d)
    export PYTHONPATH=$PWD/src:$PYTHONPATH
  '';

  disabledTestPaths = [
    # require uv
    "tests/test_artifact_audit.py::test_built_wheel_standard_pip_install_runs_isolated_cli"
    "tests/test_publish_testpypi_workflow.py::test_testpypi_stages_the_candidate_before_its_only_build"
    "tests/test_raw_pack.py::test_sdist_and_wheel_ship_generated_raw_modules_without_the_vendored_header"
    "tests/test_release_hygiene.py::test_frozen_no_dev_export_contains_runtime_benchmark_plugin"
  ];

  disabledTests = [
    # replace PYTHONPATH for a subprocess that needs pkcs11_check
    "test_collect_items_generate_tests_skips_stay_per_module"
    "test_collect_items_replacing_plugin_session_skip_not_module"
    "test_collect_items_shared_helper_skips_stay_distinct"
    "test_collect_items_teardown_plus_replacer_still_attributes_session"
    # expect the JSON parser to reject 20000 nested lists, which Python 3.14 accepts
    "test_compare_ledger_deep_nesting_json_envelope_exit_2"
    # count files in the temporary directory that parallel tests share
    "test_mint_failure_raises_and_cleans_up"
    "test_mint_grandchild_holding_pipe_times_out_for_real"
    "test_mint_hanging_command_times_out_for_real"
    "test_mint_keyboard_interrupt_kills_child_and_cleans_up"
    "test_mint_timeout_raises_and_cleans_up"
    # flaky when run in parallel
    "test_isolated_path_seeds_one_run_id_without_leak"
    "test_isolated_path_stale_run_id_not_inherited_but_restored"
  ];

  nativeInstallCheckInputs = [ versionCheckHook ];

  pythonImportsCheck = [ "pkcs11_check" ];

  meta = {
    description = "Vendor-neutral PKCS#11 behaviour and conformance test client";
    homepage = "https://github.com/mingulov/pkcs11-check";
    changelog = "https://github.com/mingulov/pkcs11-check/blob/${finalAttrs.src.tag}/CHANGELOG.md";
    license = with lib.licenses; [
      mit
      asl20
    ];
    maintainers = with lib.maintainers; [ princemachiavelli ];
    mainProgram = "pkcs11-check";
  };
})
