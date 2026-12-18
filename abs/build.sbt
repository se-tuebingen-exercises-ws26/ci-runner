scalaOrganization := "ch.epfl.lara"
scalaVersion := "3.10.1-RC1-bin-20260903-e1f9361-NIGHTLY"
 
libraryDependencies += "org.scalameta" %% "munit" % "1.3.6" % Test
libraryDependencies += "ch.epfl.lara" %% "stainless-library" % "0.11.2"
scalacOptions += "-experimental"
addCompilerPlugin(("ch.epfl.lara" % "stainless-dotty-plugin" % "0.11.2").cross(CrossVersion.full))