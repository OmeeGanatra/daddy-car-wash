-- Hindi for the catalogue a customer chooses from.
--
-- The same shape `notification_templates` already uses (D-see 20260912120016):
-- a nullable `_hi` column beside each English one, and a reader that falls back
-- to English when it is null. Nullable rather than not-null-with-default so a
-- service added without a translation is *visibly* English rather than
-- silently showing an empty name, and so this migration does not have to
-- invent copy for rows that already exist.
--
-- Only the columns a customer reads. `slug` stays as it is: it is an
-- identifier, matched on in seeds and code.

alter table service_categories add column name_hi text;

alter table services
  add column name_hi        text,
  add column description_hi text;

alter table addons
  add column name_hi        text,
  add column description_hi text;

-- Zone names appear under the travel fee on the price breakdown, which is the
-- one line on that screen a customer is most likely to query.
alter table zones add column name_hi text;

comment on column services.name_hi is
  'Hindi name. Null means no translation yet; readers fall back to name.';
comment on column zones.name_hi is
  'Hindi name. Null means no translation yet; readers fall back to name.';
