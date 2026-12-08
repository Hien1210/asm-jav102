# PetCare - ASM JAV102

Web scaffold: Java 17, Jakarta Servlet 6.0, JSP 3.1, JSTL 3 and SQL Server.
Runtime target: Apache Tomcat 10.1. Use jakarta.servlet imports, not javax.servlet.

## Structure
- src/main/java/com/petcare/controllers: HTTP servlets
- models: data models; daos: SQL access; services: business logic
- utils: DBUtil, configuration, session, validation and date utilities
- filter, listener, websocket: reserved packages, no implementation yet
- src/main/resources: server-side configuration
- src/main/webapp: JSP views by customer, staff and admin roles
- src/main/webapp/assets: public CSS, JavaScript and images
- src/main/webapp/WEB-INF: web.xml and shared JSP includes
- database/petcare.sql: SQL schema; original PetCare.md is preserved
- docs/legacy-swing: archived desktop scaffold, excluded from compilation

## Build and run
1. Open pom.xml in IntelliJ and reload Maven. Select JDK 17+.
2. Run `mvn clean package` (or the Maven package lifecycle in IntelliJ).
3. Deploy target/petcare.war to Apache Tomcat 10.1.
4. Visit http://localhost:8080/petcare/ or /petcare/home.

### Run from the VS Code terminal (PowerShell, Windows)

Open this repository in VS Code, then open **Terminal > New Terminal**. The project needs JDK 17, Maven, and Tomcat 10.1. On the current development machine, Java 17 is installed; Maven and Tomcat are at the paths below. Replace those paths if using another machine. `mvn` is not on this machine's PATH, so invoke `mvn.cmd` by its full path.

```powershell
$project = (Get-Location).Path
$env:JAVA_HOME = 'C:\Program Files\Java\jdk-17'
$mvn = 'D:\IntelliJ IDEA 2026.1.1\plugins\maven-plugin\lib\maven3\bin\mvn.cmd'
$tomcat = 'D:\apache-tomcat-10.1.54-windows-x64\apache-tomcat-10.1.54'
$base = Join-Path $project 'target\vscode-tomcat'

& $mvn clean package
New-Item -ItemType Directory -Force $base, "$base\bin", "$base\conf", "$base\logs", "$base\temp", "$base\webapps", "$base\work" | Out-Null
Copy-Item -Path "$tomcat\conf\*" -Destination "$base\conf" -Recurse -Force
$serverXml = Join-Path $base 'conf\server.xml'
(Get-Content -LiteralPath $serverXml -Raw).Replace('<Server port="8005"', '<Server port="8006"').Replace('<Connector port="8080"', '<Connector port="8081"') | Set-Content -LiteralPath $serverXml
Copy-Item -LiteralPath 'target\petcare.war' -Destination "$base\webapps\petcare.war" -Force

$env:CATALINA_HOME = $tomcat
$env:CATALINA_BASE = $base
$env:CATALINA_OPTS = '-Dpetcare.config="' + (Join-Path $project 'application-local.properties') + '"'
& "$tomcat\bin\catalina.bat" run
```

Open <http://localhost:8081/petcare/> (or <http://localhost:8081/petcare/home>). Initial deployment may take about 30 seconds. Press **Ctrl+C** in the terminal to stop Tomcat. Port 8081 is used because 8080 is occupied on this development machine. `application-local.properties` must exist in the project root and contain working database settings; it is excluded from the WAR. After changing code, stop Tomcat, run `& $mvn package` (without `clean`, which would delete the separate Tomcat directory), copy the new WAR to `$base\webapps\petcare.war`, then start Tomcat with the last command above.

This is a structure scaffold. JSP pages contain placeholders only.
Login, authorization filters, CRUD, booking and payments
are not implemented. Role folders are not access controls; do not place real
user data in these pages until authentication and authorization are implemented.
No database script was executed. The application no longer uses Main.java.
## JSP naming (following the sample project)
- TrangChu.jsp
- DangNhap.jsp
- register.jsp
- customer/quanLyThuCung.jsp
- customer/datLich.jsp
- customer/lichHenDanhSach.jsp
- staff/quanLyLichHen.jsp
- staff/lichLamViec.jsp
- admin/quanLiTaiKhoan.jsp
- admin/quanLyDichVu.jsp
- admin/quanLyCombo.jsp
- admin/quanLyPhong.jsp
- admin/quanLyCaLamViec.jsp

## Java naming
Model class and file names match database table names exactly: Users.java, Pets.java, Appointments.java. Every table has a model scaffold.
DAOs use paired XxxDAO interfaces and XxxDAOImpl classes, matching the reference.
Controllers use XxxServlet names; only TrangChuServlet currently has a URL mapping.
Other controllers and DAO implementations are empty scaffolds, with no business logic.
DatabaseConnection was renamed to utils/DBUtil; Session to SessionUtil; Validator to ValidationUtil.

Controllers now use Vietnamese names without accents, e.g. QuanLyTaiKhoanServlet and DatLichServlet.

## SQL Server connection
DBUtil.getConnection() reads DB_HOST, DB_PORT, DB_NAME, DB_USER and DB_PASSWORD
from environment variables, overriding application.properties and the external file.
Alternatively set this IntelliJ Run Configuration VM option (also for Tomcat):

    -Dpetcare.config=F:/asm-jav102/application-local.properties

The external application-local.properties is ignored by Git and is outside
src/main/resources so it is not packaged into the WAR. Do not copy it there.
Run com.petcare.utils.DatabaseConnectionTest to check with SELECT 1.
Use try (Connection connection = DBUtil.getConnection()) in DAO methods.

The previous local development configuration enabled trustServerCertificate because the server's
certificate is not trusted by this Java installation. Traffic remains encrypted,
but server identity is not verified in this local configuration. The shared default
remains false; configure a trusted certificate for deployed environments.

Connection status: server reachable; SQL Server returned login failure 18456.
Verify credentials and that petcare_backend has access to the PetCare database.
## URL configuration update
External configuration supports db.url, db.username and db.password; DB_URL, DB_USER and DB_PASSWORD override those keys. An explicit db.url controls TLS options.
The current external file keeps trustServerCertificate=false. Java currently rejects the server certificate; configure a trusted certificate/truststore to use this setting.

## Current TLS configuration
The public certificate was copied from C:/PetCare-Certs/petcare-sqlserver.cer.
Its SHA-1 thumbprint matches the supplied reference:
657A12AE9D335F04FB9068B56770333232F8F7E0.
The certificate includes DNS hung211.tail1f20d2.ts.net.
A separate PKCS12 truststore is stored at certs/petcare-truststore.p12.
The external application-local.properties supplies db.trustStore and
 db.trustStorePassword; neither credentials nor truststore are packaged in WAR.
TLS verification succeeded with encrypt=true and trustServerCertificate=false.
The latest SELECT 1 test was blocked by SQL Server login error 18456.
The database administrator must inspect the server ERRORLOG state for this login.
## Unified web directory
All deployed JSP and assets now reside under src/main/webapp.
The old web scaffold is preserved outside the build in docs/legacy-web.
The new index.jsp, login.jsp, register.jsp and WEB-INF/web.xml are retained.
Admin, staff and customer placeholder pages and their assets were copied across.

### Tailscale SQL hostname update (2026-11-26)
The server's current MagicDNS name is bunnny.tail1f20d2.ts.net (100.90.157.31), TCP port 1433. The former hung211 hostname no longer resolves. Update the server hostname in your ignored application-local.properties or DB_URL, then restart Tomcat. Direct JDBC against the new hostname was verified with a read-only query. Local configuration files are not distributed by Git.
