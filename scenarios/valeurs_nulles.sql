-- Des commandes arrivent sans client : la contrainte not null de stg_orders refuse le chargement.
update raw.orders set user_id = null where id in (7, 23, 58);
