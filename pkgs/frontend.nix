{fetchzip}:
fetchzip rec {
  pname = "inventree-frontend";
  version = "1.1.10";
  name = "inventree-frontend";
  url = "https://github.com/inventree/InvenTree/releases/download/${version}/frontend-build.zip";
  hash = "sha256-+V/b1x4nS2Mba6BW7ET7PwDYO72M8Yr0z8iKDElImHc=";
  stripRoot = false;
}
