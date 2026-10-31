# Pipeline-ETL : dépôt d'essai du pipeline auto-réparateur

Projet dbt minimal qui sert à essayer l'agent pour de vrai, avec l'App GitHub :
la panne est détectée, le correctif est testé en sandbox, puis proposé en
**Pull Request** sur ce dépôt. L'approuver depuis la file de validation la fusionne.

## La panne

La source `stg_orders` a renommé sa colonne `amount_eur` en `amount`, mais le
modèle `models/marts/fct_orders.sql` lit toujours `amount_eur` :

```
Database Error in model fct_orders (models/marts/fct_orders.sql)
  column "amount_eur" does not exist
  HINT:  Perhaps you meant to reference the column "stg_orders.amount".
```

Le correctif attendu remplace `amount_eur` par `amount as amount_eur`.

## Remettre la panne après un essai

Une fois la Pull Request fusionnée, le modèle est corrigé. Pour refaire un essai,
remettre `amount_eur` à la place de `amount as amount_eur` dans
`models/marts/fct_orders.sql`, puis pousser sur `main`.

Marche à suivre complète : `docs/SIMULATION.md`, section 6, du dépôt du pipeline
auto-réparateur.
