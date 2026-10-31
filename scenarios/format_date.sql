-- Le nouveau fichier des commandes donne les dates au format JJ/MM/AAAA.
update raw.orders set order_date = to_char(cast(order_date as date), 'DD/MM/YYYY');
