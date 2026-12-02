{
  lib,
  buildPythonPackage,
  fetchFromGitHub,
  hatchling,
  hatch-vcs,
  pytest,
  pytestCheckHook,
  pytest-xdist,
}:

buildPythonPackage (finalAttrs: {
  pname = "pytest-reportlog";
  version = "1.0.0";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "pytest-dev";
    repo = "pytest-reportlog";
    tag = "v${finalAttrs.version}";
    hash = "sha256-YfHONQ4fURPDUdF1Q1rTK543sHOAK9dyrFgQrXidAaY=";
  };

  env.SETUPTOOLS_SCM_PRETEND_VERSION = finalAttrs.version;

  build-system = [
    hatchling
    hatch-vcs
  ];

  buildInputs = [ pytest ];

  nativeCheckInputs = [
    pytestCheckHook
    pytest-xdist
  ];

  pythonImportsCheck = [ "pytest_reportlog" ];

  meta = {
    description = "Pytest plugin that writes test session events to a JSON lines file";
    homepage = "https://github.com/pytest-dev/pytest-reportlog";
    changelog = "https://github.com/pytest-dev/pytest-reportlog/blob/${finalAttrs.src.tag}/CHANGELOG.rst";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ princemachiavelli ];
  };
})
