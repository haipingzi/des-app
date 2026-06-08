import '../entities/client.dart';

abstract class ClientRepository {
  Future<List<Client>> getAll();
  Future<Client?> getById(String id);
  Future<Client> save(Client client);
  Future<void> delete(String id);
  Stream<List<Client>> watchAll();
}
