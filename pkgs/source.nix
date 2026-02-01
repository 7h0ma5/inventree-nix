{
  stdenv,
  fetchFromGitHub,
  lib,
}:
stdenv.mkDerivation rec {
  pname = "inventree-source";
  version = "1.1.10";

  src = fetchFromGitHub {
    owner = "inventree";
    repo = "InvenTree";
    rev = version;
    hash = "sha256-TPB/3pFIU+ui4c+CbqIKTyAfJ/Xepm/RIhZeYhTrgI4=";
  };

  dontBuild = true;

  installPhase = ''
    cp -r . $out
  '';

  meta = with lib; {
    homepage = "https://inventree.org";
    description = "InvenTree source code";
    license = licenses.gpl3;
    platforms = platforms.all;
  };
}
