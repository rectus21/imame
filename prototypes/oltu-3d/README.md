# Oltu barrel: real mesh study

Isolated visual study, not yet the Flutter application's renderer. Three.js
0.180.0 is vendored with its MIT license. No runtime CDN dependencies.

The lathed surface includes rounded lips and an open bore. Three helical
cord meshes pass through it. MeshPhysicalMaterial uses dielectric black jet,
clearcoat and PMREM-filtered studio panels. Drag/pinch with OrbitControls;
polish, light, auto-rotation and camera reset are available. Keyboard arrows
rotate the bead when the scene is focused. Pixel ratio is capped at 2; idle
and hidden-tab rendering stop. Approx. 37k bead triangles; no iPhone frame
rate claim until device measurement.

Run `node geometry.test.js` for finite geometry and bore checks. Serve this
directory with a static HTTP server to open index.html. The private deployed
preview is under /oltu-3d/ on the existing material preview Site.
