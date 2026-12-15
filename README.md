# Sistema de Agendamento

Aplicacao web para profissionais autonomos (barbeiros, manicures etc.) cadastrarem seus servicos e controlarem os agendamentos dos clientes.

## Tecnologias

- Node.js + Express
- PostgreSQL (Supabase)
- pg (driver do PostgreSQL, SQL puro)
- jsonwebtoken (autenticacao JWT)
- bcryptjs (hash de senhas)
- dotenv (variaveis de ambiente)
- HTML, CSS e JavaScript no front-end

## Endpoints

| Metodo | Rota | Descricao | Login |
|---|---|---|---|
| POST | /auth/cadastro | Cadastra um usuario | Nao |
| POST | /auth/login | Faz login e retorna o token | Nao |
| GET | /servicos | Lista os servicos do usuario | Sim |
| GET | /servicos/:id | Busca um servico | Sim |
| POST | /servicos | Cria um servico | Sim |
| PUT | /servicos/:id | Atualiza um servico | Sim |
| DELETE | /servicos/:id | Remove um servico | Sim |
| GET | /agendamentos | Lista os agendamentos do usuario | Sim |
| GET | /agendamentos/:id | Busca um agendamento | Sim |
| POST | /agendamentos | Cria um agendamento | Sim |
| PUT | /agendamentos/:id | Atualiza um agendamento | Sim |
| DELETE | /agendamentos/:id | Remove um agendamento | Sim |
| PUT | /agendamentos/:id/concluir | Conclui o agendamento (procedure `concluir_agendamento`) | Sim |
| GET | /faturamento | Faturamento total e atendimentos (funcao `faturamento_total`) | Sim |

## Trigger, procedure e funcao

- **Trigger `trg_verificar_horario`**: antes de inserir ou alterar um agendamento, impede que o mesmo profissional tenha dois agendamentos no mesmo horario.
- **Procedure `concluir_agendamento`**: muda o status do agendamento para `concluido` e soma 1 em `total_atendimentos` do profissional (tabelas `agendamentos` e `usuarios`). Usada em `PUT /agendamentos/:id/concluir`.
- **Funcao `faturamento_total`**: retorna a soma dos precos dos servicos dos agendamentos concluidos do profissional. Usada em `GET /faturamento`.
