"""
Lancia dbt-coves usando i commenti di Unity Catalog come descrizioni delle colonne.

Si usa come dbt-coves, dalla radice del progetto, per esempio:
    python .dbt_coves/coves_uc.py generate properties -s nome_modello
    python .dbt_coves/coves_uc.py generate properties --select path:models/l2/clinops

Si appoggia a un metodo interno di dbt-coves (provato con la 1.12.4):
dopo un aggiornamento va ricontrollato.

Esempio comando generazione source.yml + modello sql e modello yml:
python .dbt_coves/coves_uc.py generate sources --database workspace_prd 
    --schemas landing --select-relations factory_details_cliente 
    --sources-destination "target/coves/sources.yml" 
    --models-destination "target/coves/{{relation}}.sql" 
    --model-props-destination "target/coves/{{relation}}.yml"
#python .dbt_coves/coves_uc. py generate sources 
#--database workspace_prd --schemas landing 
#--sources-destination "models/l1__bronze/sources.yml" 
#--select-relations <model_name> to select a model name in the schema. otherwise, by omitting it, we selectall the models
#--models-destination "models/l1__bronze/{{relation}}__l1__bronze.sql" 
#--model-props-destination "models/l1__bronze/{{relation}}__l1__bronze.yml"
"""

import sys

from dbt_coves.core.main import main
from dbt_coves.tasks.generate.base import BaseGenerateTask

_originale = BaseGenerateTask.get_metadata_columns


def _con_commenti(self, relation, cols):
    righe = _originale(self, relation, cols)
    for riga, col in zip(righe, cols):
        if not riga["description"]:
            riga["description"] = getattr(col, "comment", None) or ""
    return righe


BaseGenerateTask.get_metadata_columns = _con_commenti

if __name__ == "__main__":
    sys.exit(main())
