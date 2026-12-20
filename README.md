## Justificativa de Escolha do Banco de Dados: PostgreSQL

### 1. Robustez Relacional e Integridade de Dados
Banco relacional do PostgreSQL garante integridade através de chaves estrangeiras. Isso impede anomalias graves, como deletar um veículo que possui uma ordem de serviço vinculada.

### 2. Integração Perfeita com o Ecossistema Python/Django
O back-end do MVP utiliza o framework Django. O PostgreSQL é o banco de dados historicamente recomendado pela comunidade Django, oferecendo máxima compatibilidade com o Django ORM, estabilidade nas migrações de dados (`migrate`) e desempenho otimizado com o driver nativo `psycopg`.

### 5. Custo Zero e Escalabilidade Enterprise
Sendo uma ferramenta de código aberto de alta performance, o PostgreSQL elimina custos com licenças comerciais para a oficina. Ao mesmo tempo, caso o negócio se expanda, o banco suporta replicação e alta concorrência de múltiplos usuários (como atendentes, mecânicos e clientes via API).

---

## 📊 Análise Comparativa de Mercado

```text
=========================================================================================
      TABELA COMPARATIVA: POSTGRESQL VS OUTROS BANCOS (PARA OFICINA MECÂNICA)
=========================================================================================
Critério            | PostgreSQL  | MySQL       | SQLite      | MongoDB     | SQL Server
--------------------+-------------+-------------+-------------+-------------+------------
Custo de Licença    | Grátis      | Grátis      | Grátis      | Grátis*     | Muito Caro
Consultas Complexas | Excelente   | Média       | Ruim        | Muito Ruim  | Excelente
Vários Usuários     | Excelente   | Excelente   | Péssimo     | Excelente   | Excelente
Dados JSON (Check)  | Excelente   | Limitado    | Não tem     | Excelente   | Excelente
Conexão com Django  | Perfeita    | Boa         | Apenas Teste| Ruim        | Complexa
=========================================================================================
* Nota: O MongoDB possui versão gratuita, mas o suporte escalável em nuvem é pago.
```

*   **Por que não o SQLite?** Apesar de prático, o SQLite possui sérias restrições de concorrência, travando o arquivo de banco de dados caso múltiplos usuários tentem atualizar ordens de serviço simultaneamente.
*   **Por que não o MongoDB?** Por ser NoSQL, ele carece de mecanismos nativos eficientes para garantir a consistência relacional exigida entre tabelas cruciais do domínio (Cliente ➡️ Veículo ➡️ Peças ➡️ OS).

---

## Infraestrutura PostgreSQL

Este repositório centraliza os stacks Terraform e a pipeline de banco:

- `infra/terraform/environments/aws-postgres`: RDS PostgreSQL, subnet group nas subnets privadas da VPC da aplicação, security group permitindo a porta 5432 somente a partir do security group do EKS e política de backup.
- `infra/terraform/environments/local-postgres`: PostgreSQL StatefulSet/PVC e recursos de suporte para o ambiente Kind de desenvolvimento e CI.
- `.github/workflows/terraform-postgres.yml`: pipeline manual `plan`/`apply`/`destroy` para AWS; também valida o stack local.
- `.github/workflows/validate-terraform.yml`: formata e valida os dois stacks em push/PR, sem credenciais AWS.

### Fluxo AWS

O stack AWS pressupõe que a VPC e o cluster EKS já existam com os nomes/tags padrão (`postech-dev-vpc`, subnets privadas com tag `Type=Private` e cluster `postech-dev`). A pipeline `Terraform PostgreSQL` é independente e iniciada manualmente; ela não chama nem é chamada por workflows do `POSTECH`. A dependência é apenas dos recursos de rede/cluster que já precisam existir para o RDS se conectar ao EKS.

Configure no repositório `POSTECH-DB` os secrets `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`, `AWS_ACCOUNT_ID` e `AWS_REGION`, e crie o environment `aws-lab` com reviewers obrigatórios. As credenciais temporárias devem ser atualizadas quando o AWS Academy as renovar. O state remoto fica em `postech-tfstate-<AWS_ACCOUNT_ID>-<AWS_REGION>`, na chave `postech/aws-postgres/terraform.tfstate`.

Para um ambiente novo após o reset diário, execute manualmente: (1) no `POSTECH-INFRA-API`, `Terraform AWS (EKS)` com `operation=provision`; (2) aqui, `Terraform PostgreSQL` com `plan` e depois `apply`; (3) no `POSTECH`, faça um push na `main` para publicar a imagem e executar o deploy da API no EKS. Cada pipeline é iniciada separadamente pelo usuário.

O RDS é privado e criptografado, usa Secrets Manager para a senha master, retém backups automáticos por 7 dias e cria um snapshot final na destruição. Para iniciar um ciclo novo, execute `destroy` e depois `apply` manualmente; o banco será criado vazio e o snapshot anterior não será restaurado. Se o reset diário do AWS Academy apagar a conta ou os snapshots, eles não podem ser recuperados por esta configuração.

Na primeira execução após separar o RDS do state Terraform antigo do `POSTECH`, execute uma vez `Terraform AWS (EKS)` com `operation=recreate` e `confirm_recreate=DESTROY`. Isso remove os recursos legados e recria EKS/VPC. Depois execute aqui `apply` e, no `POSTECH`, faça o deploy da API. A migração inicial é destrutiva para os dados atuais; o RDS legado estava configurado sem snapshot final.

Para recriar um ambiente que ainda está ativo, execute `destroy` aqui antes de `recreate` no `POSTECH`; depois rode `apply` aqui e `deploy` no `POSTECH`. O `recreate` do workflow da aplicação não gerencia o RDS.

### Stack local Kind

O stack local consome um kubeconfig existente. Ao executar `infra/terraform/environments/local-postgres` fora do CI, informe o caminho com `TF_VAR_kubeconfig_path`. A senha, o token do webhook e a chave Django ficam no state local; proteja-o como credencial e não versione state, kubeconfig ou arquivos `*.tfvars`.
