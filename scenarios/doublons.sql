-- Deux paiements sont livrés deux fois : la clé primaire de stg_payments refuse le chargement.
insert into raw.payments select * from raw.payments where id in (4, 12);
