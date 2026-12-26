import unittest

from check_azure_config import check_database


class DatabaseConfigTest(unittest.TestCase):
    def test_encoded_password(self):
        check_database("postgresql+psycopg2://bambootrace_user:a%40b@db:5432/bambootrace", "a@b")

    def test_local_postgres_ssl_setting(self):
        check_database("postgresql://bambootrace_user:example@db/bambootrace?sslmode=disable", "example")

    def test_rejects_wrong_target_or_credentials(self):
        for target in ("external/bambootrace", "db/other", "db:5000/bambootrace",
                       "db/bambootrace?host=external", "db/bambootrace"):
            with self.subTest(target=target), self.assertRaises(ValueError):
                password = "wrong" if target == "db/bambootrace" else "example"
                check_database(f"postgresql://bambootrace_user:example@{target}", password)
