"""Exercise CI font downloads without network access or real delays."""
from http.client import IncompleteRead
from io import BytesIO
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch
from urllib.error import HTTPError, URLError

import fetch_noto
from font_download import download


URL = "https://example.invalid/font.ttf"


@patch("font_download.time.sleep")
@patch("font_download.urlopen")
class DownloadTests(unittest.TestCase):
    def test_service_busy_and_rate_limit(self, request, sleep):
        request.side_effect = [
            HTTPError(URL, 503, "Backend.max_conn reached", {}, None),
            HTTPError(URL, 429, "Too Many Requests", {"Retry-After": "30"}, None),
            BytesIO(b"font"),
        ]
        self.assertEqual(download(URL), b"font")
        self.assertEqual([call.args[0] for call in sleep.call_args_list], [5, 30])

    def test_bounded_retries(self, request, sleep):
        request.side_effect = URLError(TimeoutError())
        with self.assertRaises(URLError):
            download(URL)
        self.assertEqual(request.call_count, 5)
        self.assertEqual(sleep.call_count, 4)

    def test_retry_read(self, request, sleep):
        class Truncated(BytesIO):
            def read(self):
                raise IncompleteRead(b"partial")

        request.side_effect = [Truncated(), BytesIO(b"complete")]
        self.assertEqual(download(URL), b"complete")
        sleep.assert_called_once()

    def test_permanent_failure(self, request, sleep):
        request.side_effect = HTTPError(URL, 404, "Not Found", {}, None)
        with self.assertRaises(HTTPError):
            download(URL)
        sleep.assert_not_called()

    def test_long_retry_after_fails_without_retrying_early(self, request, sleep):
        request.side_effect = HTTPError(URL, 429, "Busy", {"Retry-After": "600"}, None)
        with self.assertRaises(HTTPError):
            download(URL)
        sleep.assert_not_called()

    def test_invalid_font_is_never_written(self, request, sleep):
        request.return_value = BytesIO(b"wrong font")
        with TemporaryDirectory() as directory:
            path = Path(directory) / "font.ttf"
            with patch("sys.argv", ["fetch_noto.py", "--output", str(path)]):
                with self.assertRaisesRegex(SystemExit, "checksum mismatch"):
                    fetch_noto.main()
            self.assertFalse(path.exists())
        sleep.assert_not_called()


if __name__ == "__main__":
    unittest.main()
