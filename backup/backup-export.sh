#!/usr/bin/env bash
# Fetch hostname deployment directory and format into backup prepend
# DEPLOYMENT_NAME=$HOST_NAME/$(basename $HOST_DIR)

CWD=$(pwd)
source $CWD/.env

export TZ

cd /tmp/

# validate
set -e
"$CWD/backup/validate-dropbox.sh"
set +e

#############################################
# mysqldump
#############################################
# Dump the schema first
mysqldump --no-data \
          --lock-tables=false \
          -u${MARIADB_USER} \
          -h mariadb \
          -p${MARIADB_PASSWORD} \
          ${MARIADB_DATABASE} \
          > /tmp/${MYSQL_BACKUP_NAME}.sql

# Dump data for specific content tables
mysqldump --lock-tables=false \
          -u${MARIADB_USER} \
          -h mariadb \
          -p${MARIADB_PASSWORD} \
          ${MARIADB_DATABASE} \
          aa_ability \
          aa_rank_effects \
          aa_rank_prereqs \
          aa_ranks \
          adventure_template \
          adventure_template_entry \
          adventure_template_entry_flavor \
          alternate_currency \
          auras \
          base_data \
          blocked_spells \
          books \
          char_create_combinations \
          char_create_point_allocations \
          damageshieldtypes \
          doors \
          faction_base_data \
          faction_list \
          faction_list_mod \
          fishing \
          forage \
          global_loot \
          graveyard \
          grid \
          grid_entries \
          ground_spawns \
          horses \
          items \
          ldon_trap_entries \
          ldon_trap_templates \
          lootdrop \
          lootdrop_entries \
          loottable \
          loottable_entries \
          merchantlist \
          npc_emotes \
          npc_faction \
          npc_faction_entries \
          npc_scale_global_base \
          npc_spells \
          npc_spells_effects \
          npc_spells_effects_entries \
          npc_spells_entries \
          npc_types \
          npc_types_tint \
          object \
          pets \
          pets_beastlord_data \
          pets_equipmentset \
          pets_equipmentset_entries \
          skill_caps \
          spawn2 \
          spawn_conditions \
          spawnentry \
          spawngroup \
          spells_new \
          start_zones \
          starting_items \
          task_activities \
          tasks \
          tasksets \
          tradeskill_recipe \
          tradeskill_recipe_entries \
          traps \
          tribute_levels \
          tributes \
          veteran_reward_templates \
          zone \
          zone_points \
          chatchannels \
          command_settings \
          content_flags \
          db_str \
          eqtime \
          launcher \
          launcher_zones \
          spawn_condition_values \
          spawn_events \
          level_exp_mods \
          logsys_categories \
          name_filter \
          perl_event_export_settings \
          profanity_list \
          rule_sets \
          titles \
          rule_values \
          variables \
          db_version \
          inventory_versions \
          >> /tmp/${MYSQL_BACKUP_NAME}.sql

tar -zcvf /tmp/${MYSQL_BACKUP_NAME}.tar.gz /tmp/${MYSQL_BACKUP_NAME}.sql

#############################################
# upload
#############################################
echo "# Uploading export snapshot"
dropbox_uploader.sh upload ${MYSQL_BACKUP_NAME}.tar.gz ${DEPLOYMENT_NAME:-backups}/export-snapshots/${MYSQL_BACKUP_NAME}.tar.gz

#############################################
# prune exports
#############################################
BACKUP_RETENTION=${BACKUP_RETENTION_DAYS_DB_SNAPSHOTS:-7}
BACKUP_PATH=${DEPLOYMENT_NAME:-backups}/export-snapshots
echo "# Truncating ${BACKUP_PATH} days back ${BACKUP_RETENTION}"
OUTPUT=$($CWD/backup/dropbox-list-truncation-files.pl ${BACKUP_PATH} ${BACKUP_RETENTION})
for x in $OUTPUT; do dropbox_uploader.sh delete ${BACKUP_PATH}/$x; done

#############################################
# cleanup
#############################################
echo "# Cleaning up..."
sudo rm -rf /tmp/${MYSQL_BACKUP_NAME}.*