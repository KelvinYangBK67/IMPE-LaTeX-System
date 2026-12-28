"""Bound retries for transient errors when fetching public font fixtures."""
from http.client import IncompleteRead
import sys
import time
from urllib.error import HTTPError, URLError
from urllib.request import urlopen

ATTEMPTS = 5


def download(url):
    for attempt in range(1, ATTEMPTS + 1):
        try:
            with urlopen(url, timeout=60) as response:
                return response.read()
        except (URLError, TimeoutError, ConnectionError, IncompleteRead) as error:
            if attempt == ATTEMPTS:
                raise
            delay = 5 * 2 ** (attempt - 1)
            if isinstance(error, HTTPError):
                if error.code not in (408, 429, 500, 502, 503, 504):
                    raise
                retry_after = error.headers.get("Retry-After", "")
                if retry_after.isdecimal():
                    delay = max(delay, int(retry_after))
                    if delay > 120:
                        raise
                error.close()
            elif isinstance(error, URLError) and not isinstance(
                    error.reason, (TimeoutError, ConnectionError)):
                raise
            print(f"{url}: {error}. Retrying in {delay}s (attempt {attempt + 1}/{ATTEMPTS})",
                  file=sys.stderr, flush=True)
            time.sleep(delay)
