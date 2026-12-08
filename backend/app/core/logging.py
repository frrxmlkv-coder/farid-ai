import logging
import sys


def setup_logging(production: bool) -> None:
    logging.basicConfig(
        level=logging.INFO if production else logging.DEBUG,
        format="%(asctime)s %(levelname)s [%(name)s] %(message)s",
        stream=sys.stdout,
    )
    # SQL so'rovlarini loglarga to'kmaslik
    logging.getLogger("sqlalchemy.engine").setLevel(logging.WARNING)
    logging.getLogger("httpx").setLevel(logging.WARNING)


logger = logging.getLogger("farid_ai")
