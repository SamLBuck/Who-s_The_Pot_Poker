package institute.hopesoftware;

import lombok.AllArgsConstructor;
import lombok.Getter;

@Getter
@AllArgsConstructor()
public class ConfigurationValueException extends Exception {

    private String key;

    private String legalValues;

    @Override
    public String toString() {
        return String.format("The value provided for the key %s in config.json was not a valid value\n.  It should be %s", key, legalValues);
    }

    @Override
    public String getMessage() {
        return toString();
    }
}
