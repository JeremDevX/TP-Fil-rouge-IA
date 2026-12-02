with cas as (
    select * from (values
        ('veille_des_18_ans', date '2008-01-02', date '2026-01-01', '<18'),
        ('jour_des_18_ans', date '2008-01-01', date '2026-01-01', '18-25'),
        ('jour_des_26_ans', date '2000-01-01', date '2026-01-01', '26-39'),
        ('jour_des_40_ans', date '1986-01-01', date '2026-01-01', '40-59'),
        ('jour_des_60_ans', date '1966-01-01', date '2026-01-01', '60+'),
        ('naissance_future', date '2026-01-02', date '2026-01-01', null),
        ('naissance_manquante', null, date '2026-01-01', null),
        ('reference_manquante', date '2008-01-01', null, null)
    ) as fixture(libelle, naissance, date_reference, attendu)
)

select libelle
from cas
where {{ tranche_age('naissance', 'date_reference') }} is distinct from attendu
