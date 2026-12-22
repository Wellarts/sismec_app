import 'package:flutter/material.dart';

import '../auth/perfil.dart';
import '../clientes/clientes_page.dart';

class Modulo {
  const Modulo(
      {required this.titulo,
      required this.icone,
      required this.funcoes,
      this.abrir});

  final String titulo;
  final IconData icone;
  final Set<Funcao> funcoes;

  /// null = ainda não implementado ("Em breve").
  final Widget Function(Perfil perfil)? abrir;

  bool get pronto => abrir != null;
}

/// Módulos do app e quem pode abri-los. A regra real de acesso está no banco (RLS);
/// aqui a lista só esconde o que a função não pode usar.
final _todos = <Modulo>[
  Modulo(
    titulo: 'Clientes',
    icone: Icons.people_outline,
    funcoes: Funcao.values.toSet(),
    abrir: (perfil) => ClientesPage(perfil: perfil),
  ),
  Modulo(
      titulo: 'Veículos',
      icone: Icons.directions_car_outlined,
      funcoes: Funcao.values.toSet()),
  Modulo(
      titulo: 'Ordens de serviço',
      icone: Icons.build_outlined,
      funcoes: Funcao.values.toSet()),
  Modulo(
      titulo: 'Peças e estoque',
      icone: Icons.inventory_2_outlined,
      funcoes: Funcao.values.toSet()),
  Modulo(
      titulo: 'Vendas de balcão',
      icone: Icons.point_of_sale,
      funcoes: {Funcao.admin, Funcao.atendente}),
  Modulo(
      titulo: 'Recebimentos',
      icone: Icons.payments_outlined,
      funcoes: {Funcao.admin, Funcao.atendente}),
  Modulo(
      titulo: 'Financeiro e caixa',
      icone: Icons.account_balance_wallet_outlined,
      funcoes: {Funcao.admin}),
  Modulo(
      titulo: 'Comissões',
      icone: Icons.percent,
      funcoes: Funcao.values.toSet()),
  Modulo(
      titulo: 'Mecânicos e usuários',
      icone: Icons.badge_outlined,
      funcoes: {Funcao.admin}),
  Modulo(titulo: 'Parâmetros', icone: Icons.tune, funcoes: {Funcao.admin}),
];

List<Modulo> modulosPara(Funcao funcao) =>
    _todos.where((m) => m.funcoes.contains(funcao)).toList();
