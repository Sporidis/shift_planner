import 'package:shift_planner/features/auth/domain/entities/demo_account.dart';
import 'package:shift_planner/features/auth/domain/entities/session.dart';

/// The password every demo account shares, so the screen can show it once.
const demoPassword = 'bakkerij123';

/// Sarah owns the bakery and plans it, Tom leads Gent, Lien is a student
/// in Gent. Tom and Lien are the seed data's people with those ids.
const demoAccounts = [
  DemoAccount(
    name: 'Sarah',
    fullName: 'Sarah Claes',
    roleLabel: 'Manager',
    email: 'sarah@dekorenaar.be',
    password: demoPassword,
    session: Session.manager(),
  ),
  DemoAccount(
    name: 'Tom',
    fullName: 'Tom Peeters',
    roleLabel: 'Lead of Gent',
    email: 'tom@dekorenaar.be',
    password: demoPassword,
    session: Session.lead('tom'),
  ),
  DemoAccount(
    name: 'Lien',
    fullName: 'Lien Maes',
    roleLabel: 'Employee',
    email: 'lien@dekorenaar.be',
    password: demoPassword,
    session: Session.employee('lien'),
  ),
];
