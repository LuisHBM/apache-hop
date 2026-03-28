CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
DROP TABLE IF EXISTS producoes, pesquisadores CASCADE;

CREATE TABLE IF NOT EXISTS pesquisadores (
    pesquisadores_id UUID NOT NULL DEFAULT uuid_generate_v4(),
    lattes_id VARCHAR(16) NOT NULL,
    nome VARCHAR(200) NOT NULL,
    PRIMARY KEY (pesquisadores_id)
);

CREATE TABLE IF NOT EXISTS producoes (
    producoes_id UUID NOT NULL DEFAULT uuid_generate_v4(),
    pesquisadores_id UUID NOT NULL,
    issn VARCHAR(16) NOT NULL,
    nomeArtigo TEXT NOT NULL,
    anoArtigo INTEGER NOT NULL,
    PRIMARY KEY (producoes_id),
    CONSTRAINT fkey FOREIGN KEY (pesquisadores_id) REFERENCES pesquisadores (pesquisadores_id) ON UPDATE NO ACTION ON DELETE NO ACTION
);

-- Populando as tabelas

INSERT INTO pesquisadores (pesquisadores_id, lattes_id, nome) VALUES
    ('5a2b13c1-b062-4f3b-8511-2e651e707e7c', '1234567890123451', 'Pete Graham'),
    ('8111979b-2b3f-4e4b-9e45-ae5267b2d192', '1234567890123452', 'Rachid Belaid'),
    ('c4ebd632-15f2-4545-97b7-6ca37dedf728', '1234567890123453', 'Robert Berry');

INSERT INTO producoes (pesquisadores_id, issn, nomeArtigo, anoArtigo) VALUES
    ('5a2b13c1-b062-4f3b-8511-2e651e707e7c', '1234-5678', 'Endangered species: Pandas are an endangered species', 2015),
    ('8111979b-2b3f-4e4b-9e45-ae5267b2d192', '8765-4321', 'Freedom of Speech: Freedom of speech is a necessary right', 2015),
    ('c4ebd632-15f2-4545-97b7-6ca37dedf728', '1111-2222', 'Star Wars vs Star Trek: Few words from a big fan', 2015);


-- Consultas de Busca Textual (Full Text Search - FTS)

-- Construindo o "documento" unificando pesquisador e produção
SELECT 
    prod.nomeArtigo || ' (' || pesq.nome || ')' as document_simples 
FROM producoes prod
JOIN pesquisadores pesq ON pesq.pesquisadores_id = prod.pesquisadores_id;

-- Transformando os textos em tsvector (Lexemas)
SELECT 
    to_tsvector('english', prod.nomeArtigo) || to_tsvector('simple', pesq.nome) as document_tsvector
FROM producoes prod
JOIN pesquisadores pesq ON pesq.pesquisadores_id = prod.pesquisadores_id;

-- Realizando a busca
SELECT 
    prod.producoes_id, 
    prod.nomeArtigo, 
    pesq.nome as pesquisador 
FROM producoes prod
JOIN pesquisadores pesq ON pesq.pesquisadores_id = prod.pesquisadores_id
WHERE (to_tsvector('english', prod.nomeArtigo) || to_tsvector('simple', pesq.nome)) @@ to_tsquery('english', 'Endangered & species');

-- Atribuindo pesos (Rank) com setweight e ts_rank

-- Peso 'A' para o nome do artigo e 'B' para o nome do pesquisador
SELECT 
    prod.nomeArtigo,
    pesq.nome as pesquisador,
    ts_rank(
        setweight(to_tsvector('english', prod.nomeArtigo), 'A') || 
        setweight(to_tsvector('simple', pesq.nome), 'B'), 
        to_tsquery('english', 'Endangered & species')
    ) as rank
FROM producoes prod
JOIN pesquisadores pesq ON pesq.pesquisadores_id = prod.pesquisadores_id
WHERE (
    setweight(to_tsvector('english', prod.nomeArtigo), 'A') || 
    setweight(to_tsvector('simple', pesq.nome), 'B')
) @@ to_tsquery('english', 'Endangered & species')
ORDER BY rank DESC;

-- Criando um índice diretamente considerando os pesos
CREATE INDEX idx_fts_producoes ON producoes USING gin(
    (setweight(to_tsvector('english', nomeArtigo), 'A'))
);

-- Busca por proximidade usando trigrams
CREATE EXTENSION IF NOT EXISTS pg_trgm;
SELECT 
    nomeArtigo,
    similarity(nomeArtigo, 'speciies') as similaridade
FROM producoes
WHERE similarity(nomeArtigo, 'speciies') > 0.1
ORDER BY nomeArtigo <-> 'speciies' ASC;
