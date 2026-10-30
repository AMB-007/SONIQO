import logging
from typing import Generator
from sqlalchemy import create_engine, text
from sqlalchemy.orm import sessionmaker, Session
from app.core.config import settings

logger = logging.getLogger(__name__)

# Connection pool configurations:
# - pool_size: number of persistent connections maintained in the pool
# - max_overflow: max additional temporary connections if pool is exhausted
# - pool_pre_ping: validates connections with a heartbeat before checkout
# - pool_recycle: recycles connections older than 1 hour to prevent server timeout disconnects
try:
    engine = create_engine(
        settings.get_database_url(),
        pool_size=10,
        max_overflow=20,
        pool_pre_ping=True,
        pool_recycle=3600,
        echo=settings.API_DEBUG,
    )
except Exception as e:
    logger.error("Failed to initialize database engine: %s", str(e))
    engine = None

SessionLocal = sessionmaker(
    autocommit=False,
    autoflush=False,
    bind=engine,
)


def get_db() -> Generator[Session, None, None]:
    """Request-scoped database session dependency.
    Rolls back uncommitted transactions on error and guarantees session closure.
    """
    if engine is None:
        raise RuntimeError("Database engine is not configured.")
    db = SessionLocal()
    try:
        yield db
    except Exception:
        db.rollback()
        raise
    finally:
        db.close()


def check_db_health() -> bool:
    """Performs lightweight connection test via SELECT 1 without exposing secrets."""
    if engine is None:
        return False
    try:
        with engine.connect() as conn:
            result = conn.execute(text("SELECT 1;")).scalar()
            return result == 1
    except Exception as exc:
        logger.warning("Database health check failed: %s", type(exc).__name__)
        return False
