"""Ingestion batch : charge les CSV du dataset Olist vers le data lake S3 (zone raw) en Parquet.

Les données sont copiées telles quelles (aucun nettoyage) : la zone "raw" garde une copie
fidèle de la source. Le nettoyage viendra plus tard (Spark, dbt).

Lancer depuis le dossier ingestion/ (dlt y lit le dossier .dlt/) :
    python olist_to_s3.py
"""
from pathlib import Path

import dlt
import pandas as pd

# data/olist/ à la racine du projet (dossier ignoré par Git : on ne versionne pas les données)
DATA_DIR = Path(__file__).resolve().parent.parent / "data" / "olist"


def table_name(csv_path: Path) -> str:
    """olist_orders_dataset.csv -> orders"""
    return csv_path.stem.removeprefix("olist_").removesuffix("_dataset")


def read_csv(csv_path: Path):
    """Lit un CSV et le fournit à dlt sous forme de DataFrame."""
    yield pd.read_csv(csv_path)


@dlt.source(name="olist")
def olist_source(data_dir: Path = DATA_DIR):
    csv_files = sorted(data_dir.glob("*.csv"))
    if not csv_files:
        raise FileNotFoundError(
            f"Aucun fichier CSV trouvé dans {data_dir}. "
            "Télécharge le dataset Olist (Kaggle) et dézippe-le dans ce dossier."
        )
    # Une "resource" dlt = une table. write_disposition="replace" : relancer le script
    # remplace les fichiers existants au lieu de dupliquer les données.
    return [
        dlt.resource(read_csv(path), name=table_name(path), write_disposition="replace")
        for path in csv_files
    ]


def main() -> None:
    pipeline = dlt.pipeline(
        pipeline_name="olist_to_s3",
        destination="filesystem",  # le bucket est défini dans .dlt/config.toml
        dataset_name="olist",      # -> s3://<bucket>/raw/olist/<table>/...
    )
    load_info = pipeline.run(olist_source(), loader_file_format="parquet")
    print(load_info)


if __name__ == "__main__":
    main()