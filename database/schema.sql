-- =====================================================================
-- Sistema de Agendamento - Script do banco de dados (PostgreSQL)
-- Cria as tabelas, a trigger, a procedure e a funcao usadas pela API.
-- Execute o arquivo inteiro no SQL Editor do Supabase (ou no psql).
-- =====================================================================


-- ---------------------------------------------------------------------
-- TABELAS
-- ---------------------------------------------------------------------

-- Profissional que usa o sistema (barbeiro, manicure etc.)
CREATE TABLE IF NOT EXISTS usuarios (
  id                 SERIAL PRIMARY KEY,
  nome               VARCHAR(100) NOT NULL,
  email              VARCHAR(150) NOT NULL UNIQUE,
  senha              VARCHAR(255) NOT NULL,           -- hash bcrypt
  total_atendimentos INTEGER      NOT NULL DEFAULT 0, -- atualizado pela procedure
  criado_em          TIMESTAMP    NOT NULL DEFAULT NOW()
);

-- Servicos oferecidos pelo profissional (1 usuario : N servicos)
CREATE TABLE IF NOT EXISTS servicos (
  id         SERIAL PRIMARY KEY,
  usuario_id INTEGER       NOT NULL REFERENCES usuarios (id) ON DELETE CASCADE,
  nome       VARCHAR(100)  NOT NULL,
  preco      NUMERIC(10,2) NOT NULL CHECK (preco >= 0),
  duracao    INTEGER       NOT NULL CHECK (duracao > 0) -- em minutos
);

-- Agendamentos de clientes (1 servico : N agendamentos)
CREATE TABLE IF NOT EXISTS agendamentos (
  id               SERIAL PRIMARY KEY,
  servico_id       INTEGER      NOT NULL REFERENCES servicos (id) ON DELETE CASCADE,
  cliente_nome     VARCHAR(100) NOT NULL,
  cliente_telefone VARCHAR(20)  NOT NULL,
  data_hora        TIMESTAMP    NOT NULL,
  status           VARCHAR(20)  NOT NULL DEFAULT 'agendado'
                   CHECK (status IN ('agendado', 'concluido'))
);

CREATE INDEX IF NOT EXISTS idx_servicos_usuario     ON servicos (usuario_id);
CREATE INDEX IF NOT EXISTS idx_agendamentos_servico ON agendamentos (servico_id);


-- ---------------------------------------------------------------------
-- TRIGGER: trg_verificar_horario
-- Impede que o mesmo profissional tenha dois agendamentos no mesmo
-- horario. Roda antes de INSERT e UPDATE em agendamentos.
-- O erro (RAISE EXCEPTION, codigo P0001) e devolvido pela API como 400.
-- ---------------------------------------------------------------------

CREATE OR REPLACE FUNCTION verificar_horario()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
  v_usuario_id INTEGER;
BEGIN
  SELECT usuario_id INTO v_usuario_id
  FROM servicos
  WHERE id = NEW.servico_id;

  IF EXISTS (
    SELECT 1
    FROM agendamentos a
    JOIN servicos s ON s.id = a.servico_id
    WHERE s.usuario_id = v_usuario_id
      AND a.data_hora = NEW.data_hora
      AND a.id <> COALESCE(NEW.id, 0)
  ) THEN
    RAISE EXCEPTION 'Ja existe um agendamento neste horario';
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_verificar_horario ON agendamentos;

CREATE TRIGGER trg_verificar_horario
BEFORE INSERT OR UPDATE OF servico_id, data_hora ON agendamentos
FOR EACH ROW
EXECUTE FUNCTION verificar_horario();


-- ---------------------------------------------------------------------
-- PROCEDURE: concluir_agendamento
-- Envolve duas tabelas: marca o agendamento como 'concluido' e soma 1
-- em usuarios.total_atendimentos do profissional dono do servico.
-- Usada em: PUT /agendamentos/:id/concluir
-- ---------------------------------------------------------------------

CREATE OR REPLACE PROCEDURE concluir_agendamento(p_agendamento_id INTEGER)
LANGUAGE plpgsql
AS $$
DECLARE
  v_status     VARCHAR(20);
  v_usuario_id INTEGER;
BEGIN
  SELECT a.status, s.usuario_id
    INTO v_status, v_usuario_id
  FROM agendamentos a
  JOIN servicos s ON s.id = a.servico_id
  WHERE a.id = p_agendamento_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Agendamento nao encontrado';
  END IF;

  IF v_status = 'concluido' THEN
    RAISE EXCEPTION 'Este agendamento ja foi concluido';
  END IF;

  UPDATE agendamentos
  SET status = 'concluido'
  WHERE id = p_agendamento_id;

  UPDATE usuarios
  SET total_atendimentos = total_atendimentos + 1
  WHERE id = v_usuario_id;
END;
$$;


-- ---------------------------------------------------------------------
-- FUNCAO: faturamento_total
-- Retorna a soma dos precos dos servicos dos agendamentos concluidos
-- de um profissional.
-- Usada em: GET /faturamento
-- ---------------------------------------------------------------------

CREATE OR REPLACE FUNCTION faturamento_total(p_usuario_id INTEGER)
RETURNS NUMERIC(10,2)
LANGUAGE plpgsql
AS $$
DECLARE
  v_total NUMERIC(10,2);
BEGIN
  SELECT COALESCE(SUM(s.preco), 0)
    INTO v_total
  FROM agendamentos a
  JOIN servicos s ON s.id = a.servico_id
  WHERE s.usuario_id = p_usuario_id
    AND a.status = 'concluido';

  RETURN v_total;
END;
$$;
