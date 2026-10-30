from sqlalchemy import BigInteger, Integer
from sqlalchemy.orm import DeclarativeBase

# BigIntId renders as BIGINT on MySQL and INTEGER on SQLite to support auto-increment across both engines.
BigIntId = BigInteger().with_variant(Integer, "sqlite")


class Base(DeclarativeBase):
    pass
