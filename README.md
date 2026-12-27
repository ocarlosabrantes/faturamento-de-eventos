# Faturamento de Eventos no Protheus

Customização para TOTVS Protheus, em TLPP e AdvPL, que fatura as inscrições de um evento. Quando o título do participante é totalmente baixado no Contas a Receber, a rotina gera o pedido de venda e registra o participante no evento, com o número do pedido e os dados do título.

## O problema

Cada participante de um evento tem um título a receber. Sem a rotina, depois do pagamento alguém precisa conferir a baixa, digitar o pedido de venda e anotar quem já foi faturado. Aqui, isso é feito em lote, a partir da própria tela de Baixas a Receber.

## Fluxo

```mermaid
flowchart TD
    A["Baixas a Receber (FINA070)"] --> B["Botão: Faturamento do Evento"]
    B --> C["Busca títulos com saldo zero e evento preenchido"]
    C --> D{"Evento existe na Z01?"}
    D -- Não --> H["Próximo título"]
    D -- Sim --> E{"Título já vinculado na Z02?"}
    E -- Sim --> H
    E -- Não --> F["Gera o pedido de venda (MATA410)"]
    F -- Erro --> H
    F -- Sucesso --> G["Grava o participante na Z02"]
    G --> H
```

## Fontes

| Arquivo | Função | Responsabilidade |
|---|---|---|
| `PE_FA070BUT.prw` | `FA070BUT` | Ponto de entrada que inclui a opção "Faturamento do Evento" na rotina de Baixas a Receber |
| `custom.gera.pedido.tlpp` | `GeraPed` | Seleciona os títulos, gera os pedidos e vincula os participantes |
| `custom.cadastros.evento.tlpp` | `EventoZ01` | Cadastro de eventos e participantes em MVC, no formato mestre-detalhe |

### Ponto de entrada

O `FA070BUT` adiciona a opção ao `aRotina` e chama a função pelo namespace: `custom.gera.pedido.U_GeraPed()`. Documentação: [FA070BUT no TDN](https://tdn.totvs.com.br/pages/releaseview.action?pageId=901948168).

### Geração dos pedidos

- A tela de processamento usa `tNewProcess`, com régua de progresso.
- A consulta à SE1 usa `MPSysOpenQuery` com parâmetros (bind), sem concatenar valores no SQL.
- O pedido é incluído por `MSExecAuto` na `MATA410`, passando pelas validações padrão do Protheus.
- O pedido tem um item, com quantidade 1. Produto, TES, condição de pagamento e valor vêm do evento; cliente e loja vêm do título.
- O participante é gravado pelo modelo MVC do cadastro, carregado com `FWLoadModel`. Assim, a rotina automática segue as mesmas regras da tela.

### Cadastro de eventos

- `Z01MASTER` guarda os dados do evento, e `Z02DETAIL` é a grade de participantes.
- As tabelas são relacionadas por `Z02_ID = Z01_ID`.
- `SetUniqueLine` impede que o mesmo título apareça duas vezes no evento.
- `SetOptional` permite cadastrar um evento ainda sem participantes.

## Estrutura de dados

### Campo customizado na SE1

| Campo | Uso |
|---|---|
| `E1_XEVENTO` | Código do evento. Deve ter o mesmo tipo e tamanho de `Z01_ID` |

### Z01: Eventos

| Campo | Uso |
|---|---|
| `Z01_FILIAL` | Filial |
| `Z01_ID` | Código do evento |
| `Z01_PROD` | Produto do pedido |
| `Z01_TES` | TES do pedido |
| `Z01_COND` | Condição de pagamento |
| `Z01_VALOR` | Valor do pedido |

### Z02: Participantes

| Campo | Uso |
|---|---|
| `Z02_FILIAL`, `Z02_ID` | Filial e código do evento |
| `Z02_CLIENT`, `Z02_LOJA`, `Z02_NOME` | Cliente |
| `Z02_PREFIX`, `Z02_NUM`, `Z02_PARCEL`, `Z02_TIPO` | Chave do título |
| `Z02_BAIXA` | Data da baixa |
| `Z02_PEDIDO`, `Z02_DTPED` | Número e emissão do pedido de venda |

### Índices

| Tabela | Ordem | Chave | Uso |
|---|---|---|---|
| Z01 | 1 | `Z01_FILIAL+Z01_ID` | Localizar o evento |
| Z02 | 1 | `Z02_FILIAL+Z02_ID+Z02_PREFIX+Z02_NUM+Z02_PARCEL+Z02_TIPO` | Relacionar os participantes ao evento |
| Z02 | 2 | `Z02_FILIAL+Z02_PREFIX+Z02_NUM+Z02_PARCEL+Z02_TIPO` | Verificar se o título já foi faturado |

## Instalação

1. No Configurador, crie as tabelas Z01 e Z02, os índices e o campo `E1_XEVENTO`.
2. Compile os três fontes. Eles usam a codificação Windows-1252.
3. Inclua `custom.cadastros.evento.U_EventoZ01()` no menu.

## Como testar

1. Cadastre um evento com produto, TES, condição de pagamento e valor.
2. Inclua um título a receber com o evento em `E1_XEVENTO`.
3. Faça a baixa total do título. Títulos com baixa parcial não são selecionados.
4. Em Baixas a Receber, na mesma filial, execute **Faturamento do Evento**.
5. Confira o pedido gerado e o participante no cadastro do evento.
6. Execute de novo: o título já faturado deve ser ignorado.
