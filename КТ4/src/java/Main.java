import java.nio.file.Path;

public final class Main {
    private Main() {}
    public static void main(String[] args) {
        try {
            if (args.length == 1 || (args.length == 3 && args[1].equals("--batch"))) {
                var data = new Dataset(Json.read(Path.of(args[0])));
                System.out.println(Json.write(new ProtocolService(data).makeProtocol(args.length == 3 ? args[2] : "B1")));
                return;
            }
            if (args.length < 3) throw new IllegalArgumentException("Expected command, database and arguments");
            try (Store store = new Store(Path.of(args[1]), args[0].equals("init"))) {
                try {
                    Object result;
                    switch (args[0]) {
                        case "init" -> { count(args,3); store.initialize(Path.of(args[2])); result = "ready"; }
                        case "show" -> { count(args,3); result = store.protocol(args[2]); }
                        case "approve" -> { count(args,5); result = store.approve(args[2],args[3],args[4]); }
                        case "measure" -> {
                            count(args,9);
                            result = store.measure(args[2],args[3],args[4],args[5],
                                    Double.parseDouble(args[6]),args[7],args[8]);
                        }
                        default -> throw new IllegalArgumentException("Unknown command");
                    }
                    store.commit();
                    System.out.println(Json.write(result));
                } catch (Exception ex) {
                    store.rollback();
                    throw ex;
                }
            }
        } catch (Exception ex) {
            System.err.println("Error: " + ex.getMessage());
            System.exit(2);
        }
    }
    private static void count(String[] args, int expected) {
        if (args.length != expected) throw new IllegalArgumentException("Wrong argument count");
    }
}
