package institute.hopesoftware;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

import software.amazon.awscdk.services.dynamodb.AttributeType;
import software.amazon.awscdk.services.dynamodb.BillingMode;
import software.constructs.Node;

public class DynamoDBConfiguration {

    private List<TableConfiguration> tables;
    private boolean enabled;

    private DynamoDBConfiguration(List<TableConfiguration> tables, boolean enabled) {
        this.tables = tables;
        this.enabled = enabled;
    }

    public List<TableConfiguration> getTables() {
        return tables;
    }

    public boolean isEnabled() {
        return enabled;
    }

    public static class TableConfiguration {
        private String logicalName;
        private KeyAttribute primaryKey;
        private KeyAttribute sortKey;
        private BillingMode billingMode;
        private List<GSIConfiguration> globalSecondaryIndexes;

        private TableConfiguration(
                String logicalName,
                KeyAttribute primaryKey,
                KeyAttribute sortKey,
                BillingMode billingMode,
                List<GSIConfiguration> globalSecondaryIndexes) {
            this.logicalName = logicalName;
            this.primaryKey = primaryKey;
            this.sortKey = sortKey;
            this.billingMode = billingMode;
            this.globalSecondaryIndexes = globalSecondaryIndexes;
        }

        public String getLogicalName() { return logicalName; }
        public KeyAttribute getPrimaryKey() { return primaryKey; }
        public KeyAttribute getSortKey() { return sortKey; }
        public BillingMode getBillingMode() { return billingMode; }
        public List<GSIConfiguration> getGlobalSecondaryIndexes() { return globalSecondaryIndexes; }
    }

    public static class GSIConfiguration {
        private String indexName;
        private KeyAttribute partitionKey;
        private KeyAttribute sortKey;

        private GSIConfiguration(String indexName, KeyAttribute partitionKey, KeyAttribute sortKey) {
            this.indexName = indexName;
            this.partitionKey = partitionKey;
            this.sortKey = sortKey;
        }

        public String getIndexName() { return indexName; }
        public KeyAttribute getPartitionKey() { return partitionKey; }
        public KeyAttribute getSortKey() { return sortKey; }
    }

    public static class KeyAttribute {
        private String name;
        private String type;

        private KeyAttribute(String name, String type) {
            this.name = name;
            this.type = type;
        }

        public String getName() { return name; }
        public String getType() { return type; }

        public AttributeType getAttributeType() throws ConfigurationTypeException {
            if (type == null) {
                throw new ConfigurationTypeException("type", "STRING|NUMBER|BINARY", null);
            }
            switch (type.toUpperCase()) {
                case "STRING": case "S": return AttributeType.STRING;
                case "NUMBER": case "N": return AttributeType.NUMBER;
                case "BINARY": case "B": return AttributeType.BINARY;
                default:
                    throw new ConfigurationTypeException("type", "STRING|NUMBER|BINARY", type);
            }
        }
    }

    @SuppressWarnings("unchecked")
    public static DynamoDBConfiguration fromContextNode(Node node) throws ConfigurationTypeException, ConfigurationValueMissingException {
        Object enabledValue = node.tryGetContext("dynamoDB.enabled");
        boolean enabled = false;

        if (enabledValue != null) {
            if (enabledValue instanceof Boolean) {
                enabled = (Boolean) enabledValue;
            } else if (enabledValue instanceof String) {
                enabled = Boolean.parseBoolean((String) enabledValue);
            } else {
                throw new ConfigurationTypeException("dynamoDB.enabled", "Boolean", enabledValue);
            }
        }

        if (!enabled) {
            return new DynamoDBConfiguration(new ArrayList<>(), false);
        }

        Object tablesValue = node.tryGetContext("dynamoDB.tables");

        if (tablesValue == null) {
            return new DynamoDBConfiguration(new ArrayList<>(), false);
        }

        if (!(tablesValue instanceof List)) {
            throw new ConfigurationTypeException("dynamoDB.tables", "List", tablesValue);
        }

        List<Object> tablesList = (List<Object>) tablesValue;

        if (tablesList.isEmpty()) {
            return new DynamoDBConfiguration(new ArrayList<>(), false);
        }

        List<TableConfiguration> tables = new ArrayList<>();

        for (int i = 0; i < tablesList.size(); i++) {
            Object tableObj = tablesList.get(i);

            if (!(tableObj instanceof Map)) {
                throw new ConfigurationTypeException(
                    String.format("dynamoDB.tables[%d]", i), "Map/Object", tableObj);
            }

            Map<String, Object> tableMap = (Map<String, Object>) tableObj;

            String logicalName = requireString(tableMap, "logicalName", i);
            String primaryKeyName = requireString(tableMap, "primaryKeyName", i);
            String primaryKeyType = requireString(tableMap, "primaryKeyType", i);
            KeyAttribute primaryKey = new KeyAttribute(primaryKeyName, primaryKeyType);

            // Sort key is optional
            KeyAttribute sortKey = null;
            String sortKeyName = optionalString(tableMap, "sortKeyName");
            String sortKeyType = optionalString(tableMap, "sortKeyType");
            if (sortKeyName != null && sortKeyType != null) {
                sortKey = new KeyAttribute(sortKeyName, sortKeyType);
            }

            BillingMode billingMode = readBillingMode(tableMap, i);
            List<GSIConfiguration> gsiConfigurations = readGSIConfigurations(tableMap, i);

            tables.add(new TableConfiguration(logicalName, primaryKey, sortKey, billingMode, gsiConfigurations));
        }

        return new DynamoDBConfiguration(tables, true);
    }

    @SuppressWarnings("unchecked")
    private static List<GSIConfiguration> readGSIConfigurations(Map<String, Object> tableMap, int tableIndex)
            throws ConfigurationTypeException, ConfigurationValueMissingException {

        List<GSIConfiguration> gsiList = new ArrayList<>();
        Object gsiValue = tableMap.get("globalSecondaryIndexes");

        if (gsiValue == null) {
            return gsiList;
        }

        if (!(gsiValue instanceof List)) {
            throw new ConfigurationTypeException(
                String.format("dynamoDB.tables[%d].globalSecondaryIndexes", tableIndex), "List", gsiValue);
        }

        List<Object> rawList = (List<Object>) gsiValue;

        for (int j = 0; j < rawList.size(); j++) {
            Object gsiObj = rawList.get(j);

            if (!(gsiObj instanceof Map)) {
                throw new ConfigurationTypeException(
                    String.format("dynamoDB.tables[%d].globalSecondaryIndexes[%d]", tableIndex, j),
                    "Map/Object", gsiObj);
            }

            Map<String, Object> gsiMap = (Map<String, Object>) gsiObj;

            String context = String.format("dynamoDB.tables[%d].globalSecondaryIndexes[%d]", tableIndex, j);
            String partitionKeyName = requireString(gsiMap, "partitionKeyName", context);
            String partitionKeyType = requireString(gsiMap, "partitionKeyType", context);
            KeyAttribute partitionKey = new KeyAttribute(partitionKeyName, partitionKeyType);

            // GSI sort key is optional
            KeyAttribute gsiSortKey = null;
            String gsiSortKeyName = optionalString(gsiMap, "sortKeyName");
            String gsiSortKeyType = optionalString(gsiMap, "sortKeyType");
            if (gsiSortKeyName != null && gsiSortKeyType != null) {
                gsiSortKey = new KeyAttribute(gsiSortKeyName, gsiSortKeyType);
            }

            // Use specified indexName if provided, otherwise compute from key names
            String indexName = optionalString(gsiMap, "indexName");
            if (indexName == null) {
                indexName = partitionKeyName;
                if (gsiSortKeyName != null) {
                    indexName = indexName + "-" + gsiSortKeyName;
                }
            }

            System.out.println("GSI index name resolved to: " + indexName);

            gsiList.add(new GSIConfiguration(indexName, partitionKey, gsiSortKey));
        }

        return gsiList;
    }

    private static BillingMode readBillingMode(Map<String, Object> tableMap, int tableIndex)
            throws ConfigurationTypeException {

        Object billingModeObj = tableMap.get("billingMode");

        if (billingModeObj == null) {
            return BillingMode.PAY_PER_REQUEST;
        }

        if (!(billingModeObj instanceof String)) {
            throw new ConfigurationTypeException(
                String.format("dynamoDB.tables[%d].billingMode", tableIndex),
                "String", billingModeObj);
        }

        switch (((String) billingModeObj).toUpperCase()) {
            case "PAY_PER_REQUEST":
            case "ON_DEMAND":
                return BillingMode.PAY_PER_REQUEST;
            case "PROVISIONED":
                return BillingMode.PROVISIONED;
            default:
                throw new ConfigurationTypeException(
                    String.format("dynamoDB.tables[%d].billingMode", tableIndex),
                    "PAY_PER_REQUEST|ON_DEMAND|PROVISIONED", billingModeObj);
        }
    }

    private static String requireString(Map<String, Object> map, String key, int tableIndex)
            throws ConfigurationTypeException, ConfigurationValueMissingException {
        return requireString(map, key, String.format("dynamoDB.tables[%d]", tableIndex));
    }

    private static String requireString(Map<String, Object> map, String key, String context)
            throws ConfigurationTypeException, ConfigurationValueMissingException {
        Object value = map.get(key);
        if (value == null) {
            throw new ConfigurationValueMissingException(String.format("%s.%s", context, key));
        }
        if (!(value instanceof String)) {
            throw new ConfigurationTypeException(String.format("%s.%s", context, key), "String", value);
        }
        return (String) value;
    }

    private static String optionalString(Map<String, Object> map, String key) {
        Object value = map.get(key);
        if (value instanceof String) {
            return (String) value;
        }
        return null;
    }
}