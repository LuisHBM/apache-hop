#!/bin/bash
psql -U postgres -d postgres -c "CREATE DATABASE BD_PESQUISADOR
 WITH
 OWNER = postgres
 ENCODING = 'UTF8'
 TABLESPACE = pg_default
 CONNECTION LIMIT = -1
 IS_TEMPLATE = False;"