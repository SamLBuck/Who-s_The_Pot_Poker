package institute.hopesoftware;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

import lombok.Getter;
import software.amazon.awscdk.services.lambda.Runtime;
import software.constructs.Node;

@Getter
public class LambdaConfiguration {
    public static final String Key = "lambda.functions";
    public static final String Key_Id = "id";
    public static final String Key_Package = "package";
    public static final String Key_Class = "class";
    public static final String Key_Method = "method";
    public static final String Key_Runtime = "runtime";

    public Map<String, LambdaFunction> functions = new HashMap<String, LambdaFunction> ();
    
    public record LambdaFunction(
        String id,
        Runtime runtime,
        String packageName,
        String className,
        String methodName
    ) {
        public String handler () {
            return String.format("%s.%s::%s", packageName, className, methodName);
        }
    }

    public boolean isEnabled () {
        return functions.size()>0;
    }
    
    public static LambdaConfiguration fromContextNode(Node node) throws ConfigurationTypeException, ConfigurationValueMissingException, ConfigurationValueException {
        LambdaConfiguration configuration = new LambdaConfiguration();

        
        List<Object> functions = (List<Object>) node.tryGetContext(Key);
        int i = -1;

        for (var f : functions) {
            i++;
            Map<String, Object> fAsMap = (Map<String, Object>) f;

            checkFunctionKey(fAsMap, Key_Id, i, String.class);
            String id = (String) fAsMap.get(Key_Id);

            checkFunctionKey(fAsMap, Key_Package, i, String.class);
            String packageName = (String) fAsMap.get(Key_Package);

            checkFunctionKey(fAsMap, Key_Class, i, String.class);
            String className = (String) fAsMap.get(Key_Class);

            checkFunctionKey(fAsMap, Key_Method, i, String.class);
            String methodName = (String) fAsMap.get(Key_Method);

            checkFunctionKey(fAsMap, Key_Runtime, i, String.class);
            String runtimeAsString = (String) fAsMap.get(Key_Runtime);

            Runtime runtime = Runtime.JAVA_17;
            try {
                runtime = runtimeFromString(runtimeAsString);
            }
            catch (IllegalArgumentException ex) {
                throw new ConfigurationValueException(Key_Runtime, "Java_17,Java_21,Java_25");
            }
            LambdaFunction function = new LambdaFunction(id, runtime, packageName, className, methodName);

            configuration.functions.put(id, function);            
        }
        return configuration;
    }   
    
    @SuppressWarnings("rawtypes")
    private static void checkFunctionKey(Map rowMap, String key, int index, Class expectedType)
            throws ConfigurationValueMissingException, ConfigurationTypeException {
        if (!rowMap.containsKey(key)) {
            throw new ConfigurationValueMissingException(String.format("%s[%d].%s", Key, index, key));
        }

        if (!rowMap.get(key).getClass().equals(expectedType)) {
             throw new ConfigurationTypeException(String.format("%s[%d].%s", Key, index, key), "String", rowMap.get(key));
        }
    }

    private static Runtime runtimeFromString(String r) {
        switch (r.toLowerCase()) {
            case "java_17":
                return Runtime.JAVA_17;
            case "java_21":
                return Runtime.JAVA_21;
            case "java_25":
                return Runtime.JAVA_25;
            default:
                throw new IllegalArgumentException();
        }
    }
}
