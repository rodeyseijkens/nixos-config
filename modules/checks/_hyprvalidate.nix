{
  python3Packages,
  fetchurl,
  fetchFromGitHub,
}: let
  luaparser = python3Packages.buildPythonPackage rec {
    pname = "luaparser";
    version = "4.2.0";
    src = fetchurl {
      url = "https://files.pythonhosted.org/packages/24/64/574e8dadf7dcc08b5c8435756b6a44ea382d14b4d3c19669dbbab112532f/luaparser-4.2.0.tar.gz";
      hash = "sha256-MV4ViLI1AL76+CRgTC0Op12viUtVBxJmNqjPqdw9djY=";
    };
    pyproject = true;
    nativeBuildInputs = with python3Packages; [setuptools];
    propagatedBuildInputs = with python3Packages; [antlr4-python3-runtime multimethod];
    meta.description = "Lua parser and AST builder in Python";
  };
in
  python3Packages.buildPythonApplication {
    pname = "hyprvalidate";
    version = "0.3.0";
    src = fetchFromGitHub {
      owner = "Paritsingla7";
      repo = "hyprvalidate";
      rev = "f2f325faa461d28d75387be34313d02299fc62a0";
      hash = "sha256-YV1Zljaio+n03888VkAQn3By+9/Nrfj50+DUtFR//gM=";
    };
    pyproject = true;
    nativeBuildInputs = with python3Packages; [setuptools];
    propagatedBuildInputs = [luaparser];
    meta.mainProgram = "hyprvalidate";
  }
