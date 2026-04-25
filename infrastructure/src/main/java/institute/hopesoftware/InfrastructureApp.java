package institute.hopesoftware;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

import dev.stratospheric.cdk.ApplicationEnvironment;
import institute.hopesoftware.Network.NetworkInputParameters;
import software.amazon.awscdk.App;
import software.amazon.awscdk.Environment;
import software.amazon.jsii.JsiiError;

public class InfrastructureApp {
    public static void main(final String[] args) {
        UserPoolConfiguration userPoolConfiguration = null;
        DbConfiguration dbConfiguration = null;
        ServiceConfiguration serviceConfiguration = null;
        VpcConfiguration vpcConfiguration = null;
        PinpointConfiguration pinpointConfiguration = null;
        DynamoDBConfiguration dynamoDBConfiguration = null;
        S3BucketConfiguration s3BucketConfiguration = null;

        App app = new App();

        Object envVarListObj = app.getNode().tryGetContext("server.environment.variables");

        @SuppressWarnings("unchecked")
        List<String> envVarNames = (List<String>) envVarListObj;

        Map<String, String> environmentVariables = new HashMap<>();

        for (String envVarName : envVarNames) {
            String value = System.getenv(envVarName);

            if (value == null || value.isBlank()) {
                System.err.println(
                        String.format("Environment variable '%s' is not set on this machine", envVarName));
                System.exit(1);
            }

            environmentVariables.put(envVarName, value);
        }

        String accountId = (String) app.getNode().tryGetContext("accountId");
        Validations.requireNonEmpty(accountId, "accountId");

        String region = (String) app.getNode().tryGetContext("region");
        Validations.requireNonEmpty(region, "region");

        String environmentName = (String) app.getNode().tryGetContext("environmentName");
        Validations.requireNonEmpty(environmentName, "environmentName");

        String applicationName = (String) app.getNode().tryGetContext("applicationName");
        Validations.requireNonEmpty(applicationName, "applicationName");

        String sslCertificateARN = (String) app.getNode().tryGetContext("sslCertificateARN");
        Validations.requireNonEmpty(sslCertificateARN, "context variable 'sslCertificateARN' must not be null");

        Environment awsEnvironment = Environment
                .builder()
                .account(accountId)
                .region(region)
                .build();

        ApplicationEnvironment applicationEnvironment = new ApplicationEnvironment(applicationName, environmentName);

        FoundationStack foundationStack = new FoundationStack(app, "FoundationStack", awsEnvironment,
                applicationEnvironment, accountId);

        try {
            userPoolConfiguration = UserPoolConfiguration.fromContextNode(app.getNode());
        } catch (Exception e) {
            System.err.println("Exception reading user pool configuration: " + e.getMessage());
            System.exit(1);
        }

        try {
            dbConfiguration = DbConfiguration.fromContextNode(app.getNode());
        } catch (Exception e) {
            System.err.println("Exception reading database configuration: " + e.getMessage());
            System.exit(1);
        }

        try {
            serviceConfiguration = ServiceConfiguration.fromContextNode(app.getNode());
        } catch (Exception e) {
            System.err.println("Exception reading service configuration: " + e.getMessage());
            System.exit(1);
        }

        try {
            vpcConfiguration = VpcConfiguration.fromContextNode(app.getNode());
        } catch (Exception e) {
            System.err.println("Exception reading VPC configuration: " + e.getMessage());
            System.exit(1);
        }

        try {
            pinpointConfiguration = PinpointConfiguration.fromContextNode(app.getNode());
        } catch (Exception e) {
            System.err.println("Exception reading Pinpoint configuration: " + e.getMessage());
            System.exit(1);
        }

        // Added DynamoDB configuration reading
        try {
            dynamoDBConfiguration = DynamoDBConfiguration.fromContextNode(app.getNode());
        } catch (Exception e) {
            System.err.println("Exception reading DynamoDB configuration: " + e.getMessage());
            System.exit(1);
        }

        try {
            s3BucketConfiguration = S3BucketConfiguration.fromContextNode(app.getNode());
        } catch (Exception e) {
            System.err.println("Exception reading S3 bucket configuration: " + e.getMessage());
            System.exit(1);
        }

        try {
            NetworkInputParameters networkInputParameters = new NetworkInputParameters()
                    .withSslCertificateArn(sslCertificateARN);

            String stackName = String.format("%s-application-stack", applicationName);
            ApplicationStack applicationStack = new ApplicationStack(
                    app, stackName, awsEnvironment, applicationEnvironment,
                    dbConfiguration,
                    serviceConfiguration,
                    userPoolConfiguration,
                    vpcConfiguration,
                    pinpointConfiguration,
                    dynamoDBConfiguration,
                    s3BucketConfiguration,
                    networkInputParameters,
                    environmentVariables);

            applicationStack.addDependency(foundationStack);

            app.synth();
        } catch (JsiiError badConfiguration) {
            String message = badConfiguration.getMessage();
            if (message.contains("clientSecret")) {
                String errorMessage = String.format(
                        "You must configure the Google Client Secret in the AWS Secrets Manager using the key %s",
                        UserPoolConfiguration.KEY_GOOGLE_LOGIN_CLIENT_SECRET);
                System.err.println(errorMessage);
                System.exit(1);
            } else {
                System.err.println(badConfiguration);
            }
        } catch (Exception ex) {
            System.err.println(ex);
            System.exit(1);
        }
    }
}
