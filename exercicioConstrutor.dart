// ============================================================
// LISTA DE PEDIDOS (dados fictícios simulando um banco de dados)
// ============================================================
//
// "final"  ->  significa "final", não pode ser trocada depois de criada
// "List"   ->  é uma LISTA (uma sequência de itens, igual uma lista de compras)
// "["  "]" ->  os colchetes delimitam o começo e o fim da lista
// "{"  "}" ->  as chaves delimitam um MAP (dicionário), que guarda pares
//              de "chave: valor" (igual um formulário com campos)
//
// O que temos aqui: uma lista de pedidos. Cada pedido é um Map (dicionário)
// com dados como ID, data, status, cliente, pagamento e itens.

final listaPedidos = [
  // ---- PEDIDO 1 ----
  {
    // DENTRO DE UM MAP:
    // "chave" : valor,
    // A chave é um texto (String) e o valor pode ser texto, número, etc.

    "id_pedido": "REQ-9872",            // "id_pedido" é o campo, "REQ-9872" é o valor (texto)
    "data_criacao": "2026-05-14T10:00:00Z", // Data no formato ISO (ano-mês-dia T hora:minuto:segundo Z = UTC)
    "status": "processando",             // Status atual do pedido: "processando", "entregue" ou "cancelado"

    // O valor de "cliente" é OUTRO MAP dentro deste Map (um "sub-formulário")
    "cliente": {
      "id_cliente": "USR-441",
      "nome": "Ana Silva",
      "email": "ana.silva@email.com",
    },

    // "pagamento" também é outro Map com os dados de pagamento
    "pagamento": {
      "metodo": "cartao_credito",        // Forma de pagamento (texto)
      "parcelas": 3,                     // Número de parcelas (número inteiro)
      "confirmado": true,                // true = verdadeiro (pagamento já confirmado)
    },

    // "itens" é uma LISTA ( [ ... ] ) de Maps, um para cada produto comprado
    "itens": [
      // Item 1 da lista de itens
      {
        "id_produto": "PROD-001",
        "nome": "Teclado Mecânico RGB",
        "preco_unitario": 349.90,        // Preço de cada unidade (número decimal)
        "quantidade": 1,                 // Quantidade comprada (número inteiro)
      },
      // Item 2 da lista de itens
      {
        "id_produto": "PROD-012",
        "nome": "Mouse Pad Extendido",
        "preco_unitario": 89.90,
        "quantidade": 2,
      },
    ],
  },

  // ---- PEDIDO 2 ----
  {
    "id_pedido": "REQ-9873",
    "data_criacao": "2026-05-14T10:15:00Z",
    "status": "entregue",
    "cliente": {
      "id_cliente": "USR-102",
      "nome": "Carlos Souza",
      "email": "carlos.s@email.com",
    },
    "pagamento": {"metodo": "pix", "parcelas": 1, "confirmado": true},
    "itens": [
      {
        "id_produto": "PROD-055",
        "nome": "Fone de Ouvido Bluetooth",
        "preco_unitario": 199.00,
        "quantidade": 1,
      },
    ],
  },
];

// ============================================================
// CLASSE PRODUTO
// ============================================================
//
// "class"  ->  é como um "molde" ou "formulário em branco".
//              Definimos a estrutura (campos) e depois criamos
//              cópias (objetos) preenchidas com dados diferentes.
//
// "final" nos campos (ex: final String id)  ->  depois de preenchido,
//              esse valor não pode ser alterado.
//
// "String" ->  texto (palavras, frases)
// "double" ->  número decimal (com vírgula: 349.90)
// "int"    ->  número inteiro (sem vírgula: 1, 2, 3)

class Produto {
  final String id;            // Ex: "PROD-001"
  final String nome;          // Ex: "Teclado Mecânico RGB"
  final double precoUnitario; // Ex: 349.90
  final int quantidade;       // Ex: 1

  // --- CONSTRUTOR PADRÃO ---
  //
  // "const"    ->  indica que esse construtor pode criar objetos constantes
  //                (que nunca mudam). É uma otimização.
  // "Produto({ ... })" -> o nome da classe + parênteses = CONSTRUTOR.
  //              É o método especial que CRIA um novo objeto.
  // "required" ->  obrigatório. Quem criar um Produto TEM que passar
  //                esses valores.
  // "this.id"  ->  "this" significa "este objeto". this.id = o campo id
  //                deste objeto que está sendo criado.
  //
  // Exemplo de uso: Produto(id: "P1", nome: "Mouse", precoUnitario: 50.0, quantidade: 2)
  //
  const Produto({
    required this.id,
    required this.nome,
    required this.precoUnitario,
    required this.quantidade,
  });

  // --- CONSTRUTOR "fromMap" ---
  //
  // "Produto.fromMap(...)" ->  é um construtor com um NOME extra (fromMap).
  //              Além do nome da classe, tem um "apelido" para diferenciar.
  //
  // "Map<String, dynamic>"  ->  é um dicionário onde:
  //      - a chave é String (texto)
  //      - o valor é dynamic (pode ser qualquer coisa: texto, número, etc.)
  //
  // "Map<String, dynamic> produtoMap"  ->  criamos uma VARIÁVEL chamada
  //              produtoMap que guarda o Map que foi passado.
  //
  // ": " (dois-pontos)  ->  INICIALIZADOR. É onde a gente "preenche" os
  //              campos do objeto usando os valores do Map.
  //
  // produtoMap['id_produto']  ->  pega o valor da chave "id_produto"
  //              dentro do Map. Os colchetes com aspas [] funcionam como
  //              "me dê o valor desta chave aqui".
  //
  // Resumo: este construtor pega um Map (dicionário) e extrai cada valor
  // para preencher os campos do Produto. É tipo "traduzir" um dicionário
  // para um objeto.
  //
  Produto.fromMap(Map<String, dynamic> produtoMap)
    : id = produtoMap['id_produto'],
      nome = produtoMap['nome'],
      precoUnitario = produtoMap['preco_unitario'],
      quantidade = produtoMap['quantidade'];

  // --- MÉTODO toString() ---
  //
  // "@override"  ->  "sobrescrever". O Dart já tem um toString() padrão
  //              (que todo objeto tem). Com @override estamos dizendo:
  //              "quero trocar o padrão pelo meu próprio".
  //
  // "String toString()"  ->  método que CONVERTE o objeto em texto (String)
  //              para podermos exibir ele na tela.
  //
  // "=>"  ->  "seta gorda" (fat arrow). É um atalho para escrever
  //              { return ...; } de forma mais curta.
  //
  // "\n"  ->  "pula para a próxima linha" (nova linha)
  // "\t"  ->  "tab" (dá um espaçamento, como se fosse um recuo)
  // "$id" ->  INTERPOLAÇÃO: pega o valor da variável id e coloca no texto
  //
  @override
  String toString() =>
      "\n\t(ID: $id | Nome: $nome | Preço Unitário: $precoUnitario | Quantidade: $quantidade )";
}

// ============================================================
// CLASSE PAGAMENTO
// ============================================================
//
// Guarda as informações de pagamento: método, parcelas e confirmação.
// "bool" ->  tipo booleano: só aceita true (verdadeiro) ou false (falso)

class Pagamento {
  final String metodo;   // Ex: "cartao_credito", "pix", "boleto"
  final int parcelas;    // Ex: 1, 3, 6, 12
  final bool confirmado; // Ex: true (pago) ou false (não pago)

  const Pagamento({
    required this.metodo,
    required this.parcelas,
    required this.confirmado,
  });

  // Construtor nomeado "fromMap": traduz um Map em objeto Pagamento
  Pagamento.fromMap(Map<String, dynamic> pagamentoMap)
    : metodo = pagamentoMap['metodo'],
      parcelas = pagamentoMap['parcelas'],
      confirmado = pagamentoMap['confirmado'];

  @override
  String toString() =>
      "Método: $metodo\n\tParcelas: $parcelas\n\tConfirmado: ${confirmado ? 'Sim' : 'Não'}";
      // OBS: ${ ... }  ->  dentro de uma string, ${
      // permite colocar uma expressão (um pequeno cálculo).
      //
      // "confirmado ? 'Sim' : 'Não'"  ->  OPERADOR TERNÁRIO.
      // Funciona como um "se... senão":
      //   SE confirmado for verdadeiro ? então mostra 'Sim'
      //   : senão mostra 'Não'
      //
      // É o mesmo que: if (confirmado) { 'Sim' } else { 'Não' }
}

// ============================================================
// CLASSE CLIENTE
// ============================================================

class Cliente {
  final String id;     // Ex: "USR-441"
  final String nome;   // Ex: "Ana Silva"
  final String email;  // Ex: "ana.silva@email.com"

  const Cliente({required this.id, required this.nome, required this.email});

  // Construtor fromMap: extrai os valores do Map
  Cliente.fromMap(Map<String, dynamic> clienteMap)
    : id = clienteMap['id_cliente'],
      nome = clienteMap['nome'],
      email = clienteMap['email'];

  @override
  String toString() => "ID: $id\n\tNome: $nome\n\tEmail: $email";
}

// ============================================================
// CLASSE PEDIDO (a classe principal)
// ============================================================
//
// COMPOSIÇÃO: a classe Pedido contém DENTRO DELA objetos de outras classes
// (Cliente, Pagamento, List<Produto>). É como uma caixa grande que guarda
// caixas menores dentro.
//
// "List<Produto>"  ->  uma LISTA onde cada item é um objeto do tipo Produto

class Pedido {
  final String id;                 // Ex: "REQ-9872"
  final String dataCriacao;        // Ex: "2026-05-14T10:00:00Z"
  final String status;             // Ex: "processando"
  final Cliente cliente;           // Aqui vai UM OBJETO Cliente (não um Map)
  final Pagamento pagamento;       // Aqui vai UM OBJETO Pagamento
  final List<Produto> itensPedido; // Aqui vai UMA LISTA DE OBJETOS Produto

  const Pedido({
    required this.id,
    required this.dataCriacao,
    required this.status,
    required this.cliente,
    required this.pagamento,
    required this.itensPedido,
  });

  // --- CONSTRUTOR fromMap do Pedido ---
  //
  // Este é o mais importante. Ele recebe o Map GRANDE do pedido completo
  // e vai convertendo cada parte usando os fromMap das outras classes.
  //
  // Passo a passo:
  //   1. Pega o texto em 'id_pedido' e guarda em id
  //   2. Pega o texto em 'data_criacao' e guarda em dataCriacao
  //   3. Pega o texto em 'status' e guarda em status
  //   4. Pega o Map dentro de 'cliente' e chama Cliente.fromMap() para
  //      convertê-lo em um objeto Cliente
  //   5. Pega o Map dentro de 'pagamento' e chama Pagamento.fromMap()
  //   6. Pega a LISTA dentro de 'itens', percorre cada item da lista,
  //      chama Produto.fromMap() para cada um, e junta tudo numa nova lista
  //
  // "(pedidoMap['itens'] as List)"  ->  "as List" é uma conversão forçada
  //      (CAST). Estamos garantindo para o Dart que aquele valor é uma Lista.
  //
  // ".map((item) => Produto.fromMap(item as Map<String, dynamic>))" ->
  //      O método .map() PERCORRE cada elemento da lista, um por um.
  //      Para cada "item" da lista, ele executa a função do lado direito
  //      da => (seta).
  //      "item as Map<String, dynamic>"  ->  converte o item para Map
  //      Chama Produto.fromMap() para converter o Map em objeto Produto.
  //
  // ".toList()"  ->  o .map() devolve um tipo genérico; .toList()
  //      transforma o resultado em uma Lista de verdade.
  //
  Pedido.fromMap(Map<String, dynamic> pedidoMap)
    : id = pedidoMap['id_pedido'],
      dataCriacao = pedidoMap['data_criacao'],
      status = pedidoMap['status'],
      cliente = Cliente.fromMap(pedidoMap['cliente']),
      pagamento = Pagamento.fromMap(pedidoMap['pagamento']),
      itensPedido = (pedidoMap['itens'] as List)
          .map((item) => Produto.fromMap(item as Map<String, dynamic>))
          .toList();

  @override
  String toString() {
    return "\nID: $id\nCriado em: $dataCriacao\nStatus: $status\nCliente:\n\t$cliente\nPagamento:\n\t$pagamento\nItens: $itensPedido";
    // Aqui usamos return (retornar) em vez de => porque o texto é longo
    // e ocupa várias linhas. É a mesma coisa, só escrito diferente.
  }
}

// ============================================================
// FUNÇÃO PRINCIPAL (main)
// ============================================================
//
// "void main()"  ->  TODO programa em Dart começa por aqui.
//      "void" significa que esta função não devolve nenhum valor.
//      "main" é o nome obrigatório da função principal.
//      "()" parênteses vazios = não recebe nenhum argumento.
//
// O que o programa faz:
//   1. Pega a lista de Maps (dados brutos) lá do começo
//   2. Converte CADA Map em um objeto Pedido usando o fromMap
//   3. Guarda os pedidos convertidos em uma nova lista
//   4. Exibe cada pedido na tela

void main() {
  // --- PASSO 1: CONVERTER ---
  //
  // "final List<Pedido> pedidos"  ->  criamos uma variável chamada
  //      "pedidos" que é uma Lista de objetos Pedido.
  //
  // "listaPedidos.map((e) => Pedido.fromMap(e))"  ->
  //      Pega a lista original (listaPedidos), PERCORRE cada elemento
  //      (que chamamos de "e"), e converte cada "e" em um Pedido.
  //
  // "e" é o nome que damos para cada elemento da lista enquanto
  // percorremos. Poderia ser qualquer nome: "item", "pedido", etc.
  //
  // ".toList()"  ->  transforma o resultado em uma lista (List) de verdade.
  //
  // LINHA A LINHA:
  //   listaPedidos       -> a lista de Maps do início
  //   .map( ... )        -> para cada Map, faz algo
  //   (e) =>             -> "e" é cada Map da lista
  //   Pedido.fromMap(e)  -> converte o Map "e" em objeto Pedido
  //   .toList()          -> junta tudo numa lista de Pedidos
  //
  final List<Pedido> pedidos = listaPedidos
      .map((e) => Pedido.fromMap(e))
      .toList();

  // --- PASSO 2: EXIBIR ---
  //
  // "pedidos.forEach(print)"  ->
  //      .forEach()  ->  "para cada" elemento da lista, execute algo.
  //      "print"     ->  é uma função do Dart que mostra algo no console.
  //
  // Estamos dizendo: "para cada pedido dentro da lista pedidos,
  // chame a função print passando esse pedido".
  // O print automaticamente chama o toString() do objeto para
  // convertê-lo em texto antes de exibir.
  //
  pedidos.forEach(print);

  // PARA FICA MAIS CLARO, daria para escrever a mesma coisa assim:
  //
  // for (int i = 0; i < pedidos.length; i++) {
  //   print(pedidos[i]);
  // }
  //
  // Ou assim:
  //
  // for (var pedido in pedidos) {
  //   print(pedido);
  // }
  //
  // .forEach(print) é só uma forma mais curta de escrever a mesma ideia.
}
