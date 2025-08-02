from sqlalchemy import create_engine, Column, String, Integer
from sqlalchemy.ext.declarative import declarative_base
from sqlalchemy.orm import sessionmaker
import os

db_file = os.environ.get("SQLITE_DB")
engine = create_engine("sqlite:///{}".format(db_file))
Base = declarative_base()

# Model
class Config(Base):
    __tablename__ = 'config'
    config_key = Column(String, primary_key=True)
    config_value = Column(String)
    created_at = Column(String)

# Session = sessionmaker(bind=engine)

