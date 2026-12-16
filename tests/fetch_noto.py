"""Download the reference font from official Noto sources; never vendor it."""
import argparse
import hashlib
from pathlib import Path
from urllib.request import urlopen

URL = 'https://raw.githubusercontent.com/notofonts/noto-fonts/main/hinted/ttf/NotoSansEgyptianHieroglyphs/NotoSansEgyptianHieroglyphs-Regular.ttf'
SHA256 = '04108b2f009bcb917df82f6aa59eea4baf02af28cd5f07e7fffb6c162454c87b'


ADDITIONAL = {
    "NotoSerifCJKtc": "234301038e76e7c35c43113785024700c4e4fe7bdce1d1fbbc42fca7e6683798",
    "NotoSansMongolian": "f82ad19e5653e710e0c30a031eebac2fc9d108a0406ca8bbc458559ef26136d4",
    "NotoSerifDevanagari": "7d4e2b1a7712840218a2726d598490647959ed1104934f3d30a72e77b7c51dad",
}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output',type=Path,default=Path('tmp/fonts/NotoSansEgyptianHieroglyphs-Regular.ttf'))
    parser.add_argument("--family", choices=ADDITIONAL)
    args=parser.parse_args()
    url = URL.replace("NotoSansEgyptianHieroglyphs", args.family) if args.family else URL
    if args.family == "NotoSerifCJKtc":
        url = "https://raw.githubusercontent.com/notofonts/noto-cjk/main/Serif/OTF/TraditionalChinese/NotoSerifCJKtc-Regular.otf"
    expected = ADDITIONAL.get(args.family, SHA256)
    with urlopen(url, timeout=60) as response:
        data=response.read()
    actual=hashlib.sha256(data).hexdigest()
    if actual!=expected:
        raise SystemExit(f'Noto checksum mismatch: expected {expected}, got {actual}')
    args.output.parent.mkdir(parents=True,exist_ok=True)
    args.output.write_bytes(data)
    print(args.output)

if __name__=='__main__':
    main()
