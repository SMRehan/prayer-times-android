# The watch app keeps its own classes that Android starts by name (activities, services, receivers and
# tiles are kept through the manifest). The feed is read with org.json, which is part of the platform.
-keep class app.prayertimes.wear.** { *; }
