import os

from sqlalchemy import URL

DB_USER = os.getenv("DB_USER", "eventadmin")
DB_PASSWORD = os.getenv("DB_PASSWORD", "CHANGE_ME")
DB_HOST = os.getenv("DB_HOST", "localhost")
DB_PORT = int(os.getenv("DB_PORT", "5432"))
DB_NAME = os.getenv("DB_NAME", "eventdb")

# URL.create safely escapes generated database passwords containing characters
# such as @, :, /, or % when constructing the SQLAlchemy connection URL.
SQLALCHEMY_DATABASE_URI = URL.create(
    drivername="postgresql+psycopg",
    username=DB_USER,
    password=DB_PASSWORD,
    host=DB_HOST,
    port=DB_PORT,
    database=DB_NAME,
)

SQLALCHEMY_TRACK_MODIFICATIONS = False
