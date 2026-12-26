import pytest
from fastapi import HTTPException
from sqlalchemy import create_engine

from app import main


def test_readiness_requires_initialized_database(monkeypatch):
    engine = create_engine("sqlite://")
    monkeypatch.setattr(main, "engine", engine)
    with pytest.raises(HTTPException) as error:
        main.ready()
    assert error.value.status_code == 503
    with engine.begin() as connection:
        connection.exec_driver_sql("CREATE TABLE users (id INTEGER)")
    assert main.ready() == {"status": "OK"}
