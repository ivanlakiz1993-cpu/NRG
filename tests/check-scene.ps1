param(
  [string[]]$Sizes = @('390,844','1024,768','1920,1080'),
  [string]$Browser = ''
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
if (!$Browser) { $Browser = @('C:\Program Files\Google\Chrome\Application\chrome.exe', 'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe') | Where-Object { Test-Path $_ } | Select-Object -First 1 }
if (!$browser) { throw 'Chrome or Edge is required for the browser checks.' }
$temp = Join-Path ([IO.Path]::GetTempPath()) ('nrg-scene-' + [guid]::NewGuid())
New-Item -ItemType Directory -Path $temp | Out-Null
$source = [IO.File]::ReadAllText((Join-Path $root 'energy-3d-scene.html'))
$checks = @'
      (async function(){
      await mapReady;
      var viewport=location.hash.slice(1).split(',').map(Number);
      document.querySelector('.screen').style.width=viewport[0]+'px';
      document.querySelector('.screen').style.height=viewport[1]+'px';resize();
      cancelAnimationFrame(raf);raf=0;
      var results=[],captures=[];
      function check(condition,name){results.push({name:name,pass:!!condition});}
      function moveTo(x){var index=nearestRouteIndex(x,-185,originalRouteEnd);scrollProgress=sceneProgressAt(index);draw();}
      try{
        check(width===viewport[0]&&height===viewport[1],'Exact requested canvas viewport');
        check(compactViewport===(width<=900||matchMedia('(pointer: coarse)').matches),'Tablet and mobile rendering profile is selected');
        camera(sceneStart);
        var initialFocal=focal;
        camera(sceneStart+120);
        check(focal===initialFocal,'Camera focal length stays fixed while following the cables');
        if(portraitMobile)check(cameraZ===at(sceneStart+120)[2]+24,'Portrait phone follows the cables without camera pullback');
        var compactCheckIndex=100;camera(compactCheckIndex);prepareView();
        if(compactViewport)check(compactLineScale<1&&cameraZ===at(compactCheckIndex)[2]+24,'Compact view uses thinner lines and retains its camera offset');
        var onscreenBuildings=streetscape.filter(building=>!building.final&&geometryOnScreen(building.screenBoundsPoints,36)).length;
        if(compactViewport)check(onscreenBuildings<streetscape.filter(building=>!building.final).length,'Off-screen buildings are culled on compact displays ('+onscreenBuildings+')');
        var curtainWallBuildings=streetscape.filter(building=>building.variant===4&&!building.final&&!building.refinedPair&&!building.businessTower);
        var curtainWallPanes=curtainWallBuildings.flatMap(building=>building.faces.flatMap(face=>face.windows));
        var towerPanes=streetscape.filter(building=>building.businessTower).flatMap(building=>building.faces.flatMap(face=>face.windows));
        check(curtainWallPanes.length>0&&curtainWallPanes.every(pane=>pane.curtainWall&&!pane.glass&&pane.row===0&&!pane.door)&&towerPanes.every(pane=>!pane.curtainWall),'Rounded facade uses full-height unframed glass panels');
        var firstRight=streetscape.find(building=>building.block===0&&building.side===1);
        var firstRightGlass=firstRight.faces.flatMap(face=>face.windows).filter(pane=>pane.lineGlazing);
        check(firstRightGlass.length>0&&firstRightGlass.every(pane=>pane.row>0&&!pane.glass&&!pane.door),'First right building has wide line-only upper glazing and a separate entrance');
        var streetPanes=streetscape.filter(building=>!building.final).flatMap(building=>building.faces.flatMap(face=>face.windows)).filter(pane=>!pane.door&&!pane.curtainWall&&!pane.lineGlazing);
        check(streetPanes.length>0&&streetPanes.every(pane=>pane.points.length===4&&!pane.arch),'All street windows use standard rectangular glazing');
        streetscape.filter(building=>!building.final).forEach(building=>building.faces.forEach(face=>face.windows.forEach(pane=>updateOpeningGeometry(pane,face))));
        var streetOpeningFaces=streetscape.filter(building=>!building.final).flatMap(building=>building.faces.flatMap(face=>face.windows.filter(pane=>!pane.curtainWall&&!pane.lineGlazing).map(pane=>({pane:pane,face:face}))));
        check(streetOpeningFaces.every(({pane,face})=>{
          var outer=pane.points.reduce((sum,p)=>sum.map((value,axis)=>value+p[axis]/4),[0,0,0]);
          var glass=pane.glass.reduce((sum,p)=>sum.map((value,axis)=>value+p[axis]/4),[0,0,0]);
          return (glass[0]-outer[0])*face.normal[0]+(glass[1]-outer[1])*face.normal[1]+(glass[2]-outer[2])*face.normal[2]<-.1*Math.hypot(...face.normal);
        }),'Street window glass is recessed along the facade normal');
        var recessedStreetOpenings=streetscape.filter(building=>!building.final).flatMap(building=>building.faces.flatMap(face=>face.windows)).filter(pane=>!pane.curtainWall&&!pane.lineGlazing);
        var invalidRecessedOpenings=recessedStreetOpenings.filter(pane=>!pane.glass||!pane.reveal||pane.reveal.length!==2||!pane.revealEdges||pane.revealEdges.length!==2||pane.reveal.some(path=>!path||path.length!==5||path[0]!==path[4]));
        check(recessedStreetOpenings.length>0&&invalidRecessedOpenings.length===0,'Windows and doors use two camera-facing recessed reveals '+invalidRecessedOpenings.length+'/'+recessedStreetOpenings.length+' '+invalidRecessedOpenings.slice(0,2).map(p=>[p.door,p.points].join(':')).join(','));
        var cameraGeometryMismatches=[],cameraGeometryStep=Math.max(1,Math.floor((journeyEnd-sceneStart)/64));
        for(var cameraIndex=sceneStart;cameraIndex<=journeyEnd;cameraIndex+=cameraGeometryStep){
          camera(cameraIndex);
          streetscape.forEach(building=>building.faces.forEach(face=>face.windows.forEach(pane=>{
            if(pane.curtainWall||pane.lineGlazing)return;
            updateOpeningGeometry(pane,face);
            if(!pane.glass||pane.reveal.length!==2||pane.revealEdges.length!==2){cameraGeometryMismatches.push(cameraIndex);return;}
            var centre=pane.points.reduce((sum,p)=>sum.map((value,axis)=>value+p[axis]/4),[0,0,0]);
            var widthAxis=pane.points[1].map((value,axis)=>value-pane.points[0][axis]);
            var heightAxis=pane.points[3].map((value,axis)=>value-pane.points[0][axis]);
            var openingWidth=Math.hypot(...widthAxis),openingHeight=Math.hypot(...heightAxis);
            var cameraOffset=[cameraX-centre[0],cameraY-centre[1],cameraZ-centre[2]];
            var sideDot=cameraOffset.reduce((sum,value,axis)=>sum+value*widthAxis[axis]/openingWidth,0);
            var verticalDot=cameraOffset.reduce((sum,value,axis)=>sum+value*heightAxis[axis]/openingHeight,0);
            var glass=pane.glass.reduce((sum,p)=>sum.map((value,axis)=>value+p[axis]/4),[0,0,0]);
            var normalLength=Math.hypot(...face.normal);
            var inset=(glass[0]-centre[0])*face.normal[0]+(glass[1]-centre[1])*face.normal[1]+(glass[2]-centre[2])*face.normal[2];
            if(pane.revealEdges[0]!== (sideDot>=0?1:3)||pane.revealEdges[1]!== (verticalDot>=0?2:0)||inset>=-.1*normalLength)
              cameraGeometryMismatches.push(cameraIndex);
          })));
        }
        check(cameraGeometryMismatches.length===0,'Window reveals track camera position from scene start through map approach '+cameraGeometryMismatches.slice(0,5).join(','));
        camera(sceneStart);
        var insetProfiles=streetscape.filter(building=>building.facadeFrameStyle!==undefined).map(building=>building.facadeFrameStyle);
        check(new Set(insetProfiles).size>=4&&insetProfiles.every(style=>style>=0&&style<5),'Window reveals are shallow and vary between buildings');
        var streetDoors=streetscape.filter(building=>!building.final).flatMap(building=>building.faces.flatMap(face=>face.windows)).filter(pane=>pane.door);
        check(streetDoors.length>0,'Street buildings retain their intended entrances');
        if(width<700)check(firstRightGlass.length>0&&firstRightGlass.every(pane=>pane.revealInset===0),'Mobile keeps the wide glass facade free of heavy reveals');
        var vaultSegments=streetscape.flatMap(building=>building.faces).filter(face=>face.roofShell);
        var vaultCaps=streetscape.flatMap(building=>building.faces).filter(face=>face.roofCap);
        check(vaultSegments.length>=48&&vaultSegments.every(face=>face.skipEdges&&face.skipEdges[1]&&face.skipEdges[3])&&vaultCaps.length>=4,'Arched roofs have continuous shells without internal segment seams');
        var savedMotion=reduceMotion,sceneClock=performance.now,reverseWindowMismatches=[];
        reduceMotion=true;performance.now=function(){return 10000;};
        function resetWindowState(){streetscape.forEach(function(building){building.faces.forEach(function(face){face.windows.forEach(function(pane){pane.lightOnset=-1;});});});}
        for(var x=0;x<=184;x+=8){
          resetWindowState();moveTo(x);var forwardWindowFrame=canvas.toDataURL();
          for(var cycle=0;cycle<3;cycle++){
            moveTo(x+18);
            for(var reverseX=x+17;reverseX>=x;reverseX--)moveTo(reverseX);
            if(canvas.toDataURL()!==forwardWindowFrame){reverseWindowMismatches.push(x+':'+cycle);break;}
          }
        }
        check(reverseWindowMismatches.length===0,'Building windows redraw consistently through repeated reverse scrolls '+reverseWindowMismatches.join(','));
        performance.now=sceneClock;reduceMotion=savedMotion;
        prepareFactoryDetails(finalFactory);
        check(finalFactory.detailPanels.length>30,'Solid workshop equipment and shell exist');
        check(finalFactory.interiorLamps.length===6,'All six current workshop light fixtures');
        check(detailAmount(1,.99)===1,'Late workshop details finish revealing');
        var panes=finalFactory.faces.flatMap(f=>f.windows);
        finalFactory.faces.forEach(face=>face.windows.forEach(pane=>updateOpeningGeometry(pane,face)));
        var factoryOpeningFaces=finalFactory.faces.flatMap(face=>face.windows.filter(pane=>pane.glass).map(pane=>({pane:pane,face:face})));
        check(factoryOpeningFaces.length>0&&factoryOpeningFaces.every(({pane,face})=>{
          var outer=pane.points.reduce((sum,p)=>sum.map((value,axis)=>value+p[axis]/4),[0,0,0]);
          var glass=pane.glass.reduce((sum,p)=>sum.map((value,axis)=>value+p[axis]/4),[0,0,0]);
          return (glass[0]-outer[0])*face.normal[0]+(glass[1]-outer[1])*face.normal[1]+(glass[2]-outer[2])*face.normal[2]<-.1*Math.hypot(...face.normal);
        }),'Workshop frames recess in the correctly oriented facade normals');
        check(new Set(panes).size===panes.length,'Facade sections do not share mutable windows');
        var recessedPanes=panes.filter(pane=>pane.glass&&pane.reveal);
        check(recessedPanes.length>0&&recessedPanes.every(pane=>pane.glass.length===4&&pane.reveal.length===2&&pane.revealEdges.length===2&&pane.reveal.every(path=>path.length===5&&path[0]===path[4])),'Workshop windows have recessed glass and two camera-facing reveals '+recessedPanes.length+'/'+panes.length);
        check(finalFactory.faces.every(face=>face.windows.every(pane=>{
          if(!pane.glass)return true;
          var outer=pane.points.reduce((sum,p)=>sum.map((value,axis)=>value+p[axis]/pane.points.length),[0,0,0]);
          var glass=pane.glass.reduce((sum,p)=>sum.map((value,axis)=>value+p[axis]/pane.glass.length),[0,0,0]);
          return Math.hypot(...outer.map((value,axis)=>value-glass[axis]))>.15;
        })),'Workshop glazing sits visibly behind the outer wall frames');
        var factoryReliefFaces=finalFactory.faces.filter(face=>face.factoryRelief).length;
        check(factoryReliefFaces>=20,'Workshop portal walls have lightweight raised support piers '+factoryReliefFaces);
        check(finalFactory.faces.every(f=>f.windows.every(w=>w.points.every(p=>p.every((v,axis)=>v>=Math.min(...f.points.map(q=>q[axis]))-.001&&v<=Math.max(...f.points.map(q=>q[axis]))+.001)))),'Every pane stays inside its own facade');
        moveTo(80);
        check(factoryPower(84,0)===0,'Facade stays dark before energy reaches entrance');
        check(factoryPower(93,0)===0,'Workshop stays dark before connection');
        var hidden=projectInto(96,3.5,-204.5,{});
        check(hidden.visible&&!visibleAt(hidden.x,hidden.y,1/hidden.depth),'Front wall occludes the left machine housing');
        captures.push({name:'approach',image:canvas.toDataURL('image/png')});
        var savedLightMotion=reduceMotion;reduceMotion=true;moveTo(99);
        check(finalFactory.visibleFrameCount>0,'Unlit workshop windows still draw complete recessed frames');
        captures.push({name:'powered-facade',image:canvas.toDataURL('image/png')});
        var litFactoryPanes=finalFactory.faces.flatMap(face=>face.windows).filter(pane=>{
          var centreX=pane.points.reduce((sum,point)=>sum+point[0]/pane.points.length,0);
          return pane.lightOn&&factoryPower(centreX-5,pane.row)>.72;
        });
        var visibleLitFactoryPanes=litFactoryPanes.filter(function(pane){
          var points=pane.glass||pane.points,projected=projectedWindow(points);
          return projected.onScreen&&windowVisible(points);
        });
        var filledFactoryPane=visibleLitFactoryPanes.some(function(pane){
          var projected=projectedWindow(pane.glass||pane.points);
          var centre=projected.vertices.reduce((sum,point)=>[sum[0]+point.x/4,sum[1]+point.y/4],[0,0]);
          var pixel=ctx.getImageData(Math.floor(centre[0]*dpr),Math.floor(centre[1]*dpr),1,1).data;
          return pixel[0]+pixel[1]+pixel[2]>45;
        });
        if(compactViewport)check(visibleLitFactoryPanes.length>0&&filledFactoryPane,'Visible powered factory panes render as filled glass rather than light strips');
        reduceMotion=savedLightMotion;
        moveTo(115);
        check(factoryPower(84,0)===1&&factoryPower(184,0)===0,'Entrance powered, rear facade still dark');
        captures.push({name:'entrance',image:canvas.toDataURL('image/png')});
        moveTo(147);
        check(factoryPower(120,0)===1&&factoryPower(165,0)===0,'Lighting follows energy through production bays');
        captures.push({name:'workshop',image:canvas.toDataURL('image/png')});
        for(var lane of [-1,0,1]){
          var cable=buildRibbon(currentRouteIndex,lane).filter(p=>p[0]>=84&&p[0]<=184);
          check(cable.length>0&&cable.every(p=>Math.abs(p[2]+185)<2.1&&p[1]>.05&&p[1]<.5),'Cable '+lane+' clears both portals and stays in channel');
        }
        moveTo(201);
        check(factoryPower(184,0)===1,'Rear facade powers after energy exits');
        captures.push({name:'exit',image:canvas.toDataURL('image/png')});
        moveTo(80);check(factoryPower(84,0)===0,'Reverse scroll restores unpowered state');
        for(var progress of [0,.2,.4,.6,1]){scrollProgress=progress;draw();}
        check(true,'Full route renders without exceptions');
        reduceMotion=true;moveTo(147);check(factoryPower(120,0)===1,'Reduced-motion mode retains deterministic lighting');reduceMotion=false;
        var begin=performance.now();for(var frame=0;frame<3;frame++)draw();
        check(true,'Stationary JavaScript submission average: '+Math.round((performance.now()-begin)/3)+' ms');
        moveTo(147);
        var ribbon=buildRibbon(currentRouteIndex,0),key=depthKey;
        draw();
        check(buildRibbon(currentRouteIndex,0)===ribbon&&depthKey===key,'Stationary frames reuse cable geometry and depth buffer');
        var paths=finalFactory.detailPaths[0].points;
        check(partialPath3D(paths,.5)===partialPath3D(paths,.5),'Unchanged reveal reuses its partial geometry');
        var trace=buildStrokeTrace(paths);draw();
        check(buildStrokeTrace(paths)===trace,'Stationary architecture reuses its visibility trace');
        var visibilityMatches=true;
        for(var sample=0;sample<200;sample++){
          var x=(sample*137%width),y=(sample*73%height),ix=Math.floor(x*depthScale),iy=Math.floor(y*depthScale);
          var nearest=depthBuffer[iy*depthWidth+ix];
          for(var oy=-1;oy<=1;oy++)for(var ox=-1;ox<=1;ox++){
            var nx=ix+ox,ny=iy+oy;
            if(nx>=0&&ny>=0&&nx<depthWidth&&ny<depthHeight)nearest=Math.min(nearest,depthBuffer[ny*depthWidth+nx]);
          }
          var inv=.0001+(sample%37)*.003;
          if(visibleAt(x,y,inv)!==(inv+.12*inv*inv+.00008>=nearest))visibilityMatches=false;
        }
        check(visibilityMatches,'Cached depth neighbourhood preserves conservative occlusion');
        reduceMotion=true;draw();var beforeResize=canvas.toDataURL();resize();
        check(canvas.toDataURL()===beforeResize,'Same-size resize restores background and scene exactly');
        target=scrollProgress;tick(performance.now());
        check(raf===0,'Reduced-motion scene stops requesting unchanged frames');
        reduceMotion=false;
        scrollProgress=target=0;tick(performance.now());
        check(raf===0,'Initial empty scene does not run an idle animation loop');
        moveTo(147);
        var savedDraw=draw,drawCount=0,hiddenDescriptor=Object.getOwnPropertyDescriptor(document,'hidden');
        draw=function(){drawCount++;savedDraw();};
        Object.defineProperty(document,'hidden',{configurable:true,value:true});
        visibilityChanged();tick(performance.now());update();
        check(raf===0&&drawCount===0,'Hidden tab neither renders nor schedules animation');
        if(hiddenDescriptor)Object.defineProperty(document,'hidden',hiddenDescriptor);else delete document.hidden;
        draw=savedDraw;
        if(width<700){moveTo(175);captures.push({name:'mobile-workshop',image:canvas.toDataURL('image/png')});}
        // Inspect the canyon from the river and while climbing the curved dam.
        moveTo(242);captures.push({name:'river-approach',image:canvas.toDataURL('image/png')});
        moveTo(296);captures.push({name:'canyon',image:canvas.toDataURL('image/png')});
        var cliff=projectInto(300,15,-185,{});
        check(cliff.visible&&visibleAt(cliff.x,cliff.y,1/cliff.depth),'River corridor remains open between the detailed cliffs');
        var front=damFront(-185,28,3),behind=damFront(-185,28,-3);
        var frontPixel=projectInto(...front,{}),behindPixel=projectInto(...behind,{});
        check(frontPixel.visible&&visibleAt(frontPixel.x,frontPixel.y,1/frontPixel.depth),'Central dam ascent stays clear of projecting piers');
        check(behindPixel.visible&&!visibleAt(behindPixel.x,behindPixel.y,1/behindPixel.depth),'Solid curved dam hides geometry behind its face');
        moveTo(334);captures.push({name:'dam-outlets',image:canvas.toDataURL('image/png')});
        var visibleJets=outletStreams.filter(p=>buildStrokeTrace(p).hasVisibleSamples);
        check(visibleJets.length>0,'Outlet jets emerge in front of the solid dam');
        var realNow=performance.now.bind(performance),waterFrames=[];
        for(var moment of [1000,1800]){
          performance.now=function(){return moment;};draw();waterFrames.push(canvas.toDataURL());
        }
        check(waterFrames[0]!==waterFrames[1],'Flowing water changes at a stationary camera');
        reduceMotion=true;waterFrames=[];
        for(var moment of [2000,2800]){
          performance.now=function(){return moment;};draw();waterFrames.push(canvas.toDataURL());
        }
        check(waterFrames[0]===waterFrames[1],'Reduced motion keeps the canyon and water stable');
        performance.now=realNow;reduceMotion=false;
        moveTo(355);captures.push({name:'dam-ascent',image:canvas.toDataURL('image/png')});
        scrollProgress=sceneProgressAt(mapRiseEnd);draw();captures.push({name:'dam-crest',image:canvas.toDataURL('image/png')});
        check(mapFinaleState(mapRiseEnd).handoff===0,'Map cable handoff stays hidden during the dam ascent');
        var cameraPoses=[];
        for(var poseIndex of [nearestRouteIndex(349,-185),nearestRouteIndex(355,-185),mapRiseEnd,mapWorldClearIndex,routeEnd]){
          camera(poseIndex);cameraPoses.push({x:cameraX,y:cameraY,z:cameraZ,forward:cameraForward.slice(),focal:focal});
        }
        check(cameraPoses.every(p=>Math.abs(p.x-cameraPoses[0].x)<.00001&&Math.abs(p.z+185)<.00001&&p.focal===cameraPoses[0].focal),'Camera keeps the reference distance without moving closer or farther during ascent');
        check(cameraPoses.every(p=>Math.abs(p.forward[0]-1)<.00001&&Math.abs(p.forward[1])+Math.abs(p.forward[2])<.00001),'Camera stays frontal without pitching or turning at the end');
        check(cameraPoses.every((p,index)=>index===0||p.y>=cameraPoses[index-1].y),'Camera movement is a monotonic vertical lift');
        check(Math.abs(cameraPoses[3].y-cameraPoses[4].y)<.00001,'Camera holds still after rising above the dam');
        scrollProgress=sceneProgressAt(mapRiseEnd);draw();
        check(mapFinaleState(mapRiseEnd).reveal===0&&mapFinaleState(mapRiseEnd+12).reveal===0,'Map stays completely hidden during the ascent and forward advance');
        scrollProgress=sceneProgressAt(mapRiseEnd+36);draw();captures.push({name:'map-handoff',image:canvas.toDataURL('image/png')});
        var handoffLayout=mapLayout(),handoffFade=mapCableFadeRange(handoffLayout),handoffPixels=ctx.getImageData(
          0,Math.floor(handoffFade.startY*dpr),canvas.width,Math.max(1,Math.floor((handoffFade.endY-handoffFade.startY)*dpr))).data;
        var visibleHandoffPixels=0;
        for(var handoffPixel=0;handoffPixel<handoffPixels.length;handoffPixel+=4)
          if(Math.max(handoffPixels[handoffPixel],handoffPixels[handoffPixel+1],handoffPixels[handoffPixel+2])>18)visibleHandoffPixels++;
        var handoffGeometry=mapCables(lanes.map(l=>buildRibbon(currentRouteIndex,l)),mapFinaleState(currentRouteIndex),handoffLayout);
        var handoffPoints=handoffGeometry.flat().filter(p=>p[1]>=handoffFade.startY&&p[1]<=handoffFade.endY);
        check(visibleHandoffPixels>0,'Conductors remain visible while fading beneath the map ('+handoffPoints.length+' vertices in fade band)');
        check(typeof maskMapLand==='undefined','Cable handoff is not cut off by a map silhouette mask');
        check(at(routeEnd)[0]>at(mapRiseEnd)[0]&&at(routeEnd)[1]===at(mapRiseEnd)[1],'Cables advance in depth on a level route after climbing');
        check(mapFinaleState(mapEntryIndex-1).power===0,'Map stays off until the conductors pass underneath');
        var originalContours=drawMapContours,mapCalls=0;
        drawMapContours=function(){mapCalls++;return originalContours.apply(this,arguments);};
        for(var beforeContact of [mapRiseEnd-20,mapRiseEnd,mapRiseEnd+12,mapWorldClearIndex]){
          scrollProgress=sceneProgressAt(beforeContact);draw();
        }
        check(mapCalls===0,'Renderer keeps map contours dark before the dam has cleared');
        check(depthFaces.length===0&&damCrest.every(p=>{var v=projectInto(p[0]+11,p[1]+4,p[2],{});return !v.visible||v.y>height;}),'Final vertical lift places even the far dam crest below the screen');
        captures.push({name:'map-advance',image:canvas.toDataURL('image/png')});
        drawMapContours=originalContours;
        check(mapLoaded&&!mapLoadError&&mapImage.naturalWidth===1177,'Original Figma map asset loads with intrinsic dimensions');
        check(mapDocument&&mapDocument.querySelectorAll('g[id^="RU-"]').length===83,'All original SVG region groups remain addressable');
        check(mapRegionSelection.length===0&&mapRegionImages.length===0,'No regions are chosen before the user supplies them');
        var layout=mapLayout();
        check(journeyEnd===mapEntryIndex+1&&sceneProgressAt(mapEntryIndex)>.99,'Scroll ends at map contact without an empty final stretch');
        check(layout.x>=0&&layout.x+layout.w<=width&&layout.y>=0&&layout.y+layout.h<=height,'Whole map fits the screen without cropping');
        check(layout.w>=width*.979||layout.h>=height*.959,'Map uses the full viewport along its limiting dimension');
        check(mapCountries.length===83&&new Set(mapCountries.map(r=>r.id)).size===83,'Burn geometry uses every original region contour, including Moscow and Leningrad');
        check(mapBurnLanes.length===3&&mapBurnLanes.every(l=>l.parts.length>0&&l.length>0),'All three conductors have continuous contour routes');
        check(Math.abs(layout.w/layout.h-1177/731.722)<.00001,'Figma map keeps its original aspect ratio');
        scrollProgress=sceneProgressAt(mapEntryIndex);draw();captures.push({name:'map-connected',image:canvas.toDataURL('image/png')});
        var connected=mapCables(lanes.map(l=>buildRibbon(routeEnd,l)),mapFinaleState(mapEntryIndex),layout);
        var entries=mapCableTargets(layout);
        var appearing=mapCables(lanes.map(l=>buildRibbon(mapRiseEnd+30,l)),{handoff:.81,absorb:0},layout);
        check(appearing.every((line,lane)=>line.every(p=>p[1]>=entries[lane][1]-.001)&&Math.hypot(line[line.length-1][0]-entries[lane][0],line[line.length-1][1]-entries[lane][1])<.001),'Streams continue beneath the map from their first visible frame, without overshoot');
        var beforeEntry=mapCables(lanes.map(l=>buildRibbon(mapWorldClearIndex,l)),mapFinaleState(mapWorldClearIndex),layout);
        check(beforeEntry.every((line,lane)=>{var a=line[line.length-1],b=connected[lane][connected[lane].length-1];return Math.hypot(a[0]-b[0],a[1]-b[1])<.001;}),'Cable tips already pass beneath the map before contact without extending then shortening');
        check(connected.every((line,lane)=>Math.hypot(line[line.length-1][0]-entries[lane][0],line[line.length-1][1]-entries[lane][1])<.001)&&entries.every(p=>p[1]>=layout.y+layout.h),'All conductors reach the map edge without separate indicators');
        check(entries[0][0]<entries[1][0]&&entries[1][0]<entries[2][0]&&entries[0][0]>layout.x&&entries[2][0]<layout.x+layout.w,'Cable ends stay spaced within the map width');
        check([0,.25,.5,.75,1].every(t=>{var points=[0,1,2].map(l=>mapCablePoint(l,t,layout));return points[2][0]-points[0][0]<=layout.w*.051&&points.every((p,l)=>Math.abs(p[0]-entries[l][0])<.001); }),'Cable bundle keeps a narrow, constant spread beneath the map');
        var fadeRange=mapCableFadeRange(layout);
        var targetY=fadeRange.startY;
        check(entries.every(p=>p[1]===targetY&&p[1]>=layout.y+layout.h&&p[1]<height),'Cable endpoints meet the map edge before fading beneath it');
        check(fadeRange.endY===(portraitMobile?height:targetY+Math.min(layout.h*.2,Math.max(1,height-targetY-6))),'Cable fade length follows the viewport profile');
        check(mapCableFadeAlpha(fadeRange.startY,fadeRange)===1&&Math.abs(mapCableFadeAlpha((fadeRange.startY+fadeRange.endY)*.5,fadeRange)-.5)<.001&&mapCableFadeAlpha(fadeRange.endY,fadeRange)===0,'Cable lines fade smoothly into darkness beneath the map');
        var fadePathSamples=Array.from({length:101},(_,index)=>mapCablePoint(1,index/100,layout));
        check(mapCableFadeAlpha(entries[0][1],fadeRange)===1&&mapCableFadeAlpha(fadeRange.endY,fadeRange)===0&&fadePathSamples.some(p=>p[1]>fadeRange.startY&&p[1]<fadeRange.endY),'Conductors pass through the fade band beneath the map');
        check(typeof drawMapIndicators==='undefined','Final map has no separate cable indicator lamps');
        mapBurnProgress=0;mapBurnLastTime=1000;advanceMapBurn(journeyEnd,1100);
        check(mapBurnProgress>0&&mapBurnProgress<.06,'Fast scrolling cannot instantly reveal the map');
        scrollProgress=target=1;mapBurnProgress=0;mapBurnLastTime=performance.now();tick(performance.now()+16);
        check(raf!==0&&mapBurnProgress<.06,'Burn continues animating after scrolling reaches the end');cancelAnimationFrame(raf);raf=0;lastTick=0;
        function simulateBurn(fps,seconds=1){mapBurnProgress=0;mapBurnLastTime=1;for(var frame=1;frame<=fps*seconds;frame++)advanceMapBurn(mapEntryIndex+1,1+frame*1000/fps);return mapBurnProgress;}
        var burn30=simulateBurn(30),burn120=simulateBurn(120);
        check(Math.abs(burn30-.5)<.002&&Math.abs(burn30-burn120)<.002,'Parallel reveal completes in two seconds without additional scrolling');
        simulateBurn(60,.4);check(mapFinaleState(mapEntryIndex+1).absorb===1,'Cable bundle fades beneath the map within 0.4 seconds');
        var counts=[];
        for(var progress of [.04,.3,.65,1]){
          scrollProgress=sceneProgressAt(routeEnd+400*progress);mapBurnProgress=progress;mapBurnLastTime=performance.now();draw();
          captures.push({name:progress===1?'map-powered':'map-burn-'+Math.round(progress*100),image:canvas.toDataURL('image/png')});
          // Measure the map separately: early cable tails contain many bright pixels,
          // especially on phones, and must not count as revealed geography.
          ctx.save();ctx.globalAlpha=1;ctx.fillStyle='#000';ctx.fillRect(0,0,width,height);
          var previousMotion=reduceMotion;reduceMotion=true;drawMapContours({power:progress,reveal:1},layout);reduceMotion=previousMotion;
          var pixels=ctx.getImageData(0,0,canvas.width,canvas.height).data,count=0,sectors=[0,0,0,0,0,0];
          for(var pixel=0;pixel<pixels.length;pixel+=4)if(Math.max(pixels[pixel],pixels[pixel+1],pixels[pixel+2])>20){
            count++;
            var sx=(pixel/4%canvas.width)/dpr,sy=Math.floor(pixel/4/canvas.width)/dpr;
            var col=Math.floor((sx-layout.x)/(layout.w/3)),row=Math.floor((sy-layout.y)/(layout.h/2));
            if(col>=0&&col<3&&row>=0&&row<2)sectors[row*3+col]++;
          }
          if(progress===.04)check(sectors.every(count=>count>0),'Contours start across all sides of the map together: '+sectors.join(', '));
          counts.push(count);ctx.restore();
          if(progress===.3){
            var sparkFrames=[];
            for(var moment of [1000,1800]){performance.now=function(){return moment;};mapBurnLastTime=moment;draw();sparkFrames.push(canvas.toDataURL());}
            check(sparkFrames[0]!==sparkFrames[1],'Ember sparks move while the contour position is held');
            reduceMotion=true;sparkFrames=[];
            for(var moment of [2000,2800]){performance.now=function(){return moment;};draw();sparkFrames.push(canvas.toDataURL());}
            check(sparkFrames[0]===sparkFrames[1],'Reduced motion keeps the revealed map and embers stable');
            performance.now=realNow;reduceMotion=false;
          }
        }
        check(counts.every((count,index)=>index===0||count>counts[index-1]),'Visible contour coverage grows through burn frames: '+counts.join(', '));
        scrollProgress=1;mapBurnProgress=1;draw();
        check(mapCables(lanes.map(l=>buildRibbon(routeEnd,l)),mapFinaleState(journeyEnd),layout).every(line=>line.length===0),'All three cables are fully absorbed at the final frame');
        check(mapFinaleState(journeyEnd).power===1,'Completed contour map remains illuminated');
        var inkContext=mapLayers[0].getContext('2d'),blank=inkContext.getImageData(0,0,1,1).data;
        check(blank[3]===0,'Contour bloom has transparent surroundings rather than an opaque rectangle');
        var colourPixels=mapPoweredLayer.getContext('2d').getImageData(0,0,mapPoweredLayer.width,mapPoweredLayer.height).data,tones=[0,0,0];
        for(var pixel=0;pixel<colourPixels.length;pixel+=4){
          if(colourPixels[pixel+3]<30)continue;
          var r=colourPixels[pixel],g=colourPixels[pixel+1],b=colourPixels[pixel+2];
          if(b>g*1.15&&g>r*1.4)tones[0]++;
          if(b>g*1.45&&r<g)tones[1]++;
          if(g>b*1.25&&g>r*1.2)tones[2]++;
        }
        check(tones.every(count=>count>10),'Powered contours retain blue, indigo and green together');
        target=scrollProgress;tick(performance.now());
        check(raf===0,'Settled powered map stops requesting idle animation frames');
        reduceMotion=true;draw();var powered=canvas.toDataURL();draw();
        check(canvas.toDataURL()===powered,'Powered map stays stable in reduced-motion mode');reduceMotion=false;
        // Exercise real region isolation, then restore the empty user selection.
        mapRegionSelection=[{id:'RU-MOW',lane:0},{id:'RU-SAK',lane:2}];await loadMapRegions();draw();
        check(mapRegionImages.length===2&&mapRegionImages.every(r=>r.image.naturalWidth===1177&&r.layer),'Selected regions render from the original SVG groups');
        captures.push({name:'map-region-check',image:canvas.toDataURL('image/png')});
        mapRegionSelection=[];await loadMapRegions();
        scrollProgress=sceneProgressAt(mapEntryIndex);draw();
        check(mapCables(lanes.map(l=>buildRibbon(routeEnd,l)),mapFinaleState(mapEntryIndex),layout).every(line=>line.length>0),'Reverse scroll restores the absorbed conductors');
        moveTo(242);check(buildStrokeTrace(hydroPaths[0].points).hasVisibleSamples,'Reverse travel restores the canyon shoreline');
      }catch(error){results.push({name:error.stack,pass:false});}
      var output=document.createElement('pre');output.id='scene-check-results';output.textContent=JSON.stringify({results:results,captures:captures});document.body.appendChild(output);
      })();
'@
$source = $source.Replace('    })();', $checks + "`n    })();")
# Capture script-level errors even if initialization fails before the test hook.
$assetBase=([Uri]($root+'\')).AbsoluteUri
$source = $source.Replace('<head>', '<head><base href="'+$assetBase+'"><script>window.onerror=function(message){document.documentElement.setAttribute("data-scene-error",message);};</script>')
$file = Join-Path $temp 'scene-check.html'
[IO.File]::WriteAllText($file,$source,[Text.UTF8Encoding]::new($false))
foreach ($size in $Sizes) {
  $stdout = Join-Path $temp ($size.Replace(',','-') + '.html')
  $stderr = Join-Path $temp ($size.Replace(',','-') + '.log')
  $profile = Join-Path $temp ('profile-' + $size.Replace(',','-'))
  $args = @('--headless=new','--disable-gpu','--no-first-run','--no-default-browser-check','--allow-file-access-from-files',"--user-data-dir=`"$profile`"", "--window-size=$size", '--dump-dom', ('"file:///' + $file.Replace('\','/') + '#' + $size + '"'))
  $process = Start-Process -FilePath $Browser -ArgumentList $args -WindowStyle Hidden -PassThru -RedirectStandardOutput $stdout -RedirectStandardError $stderr
  $deadline = [DateTime]::UtcNow.AddMinutes(5)
  while (!$process.WaitForExit(10000)) {
    if ([DateTime]::UtcNow -gt $deadline) { $process.Kill(); throw "Browser timed out. Logs: $temp" }
    Write-Output "[$size] Checking scene..."
  }
  $deadline = [DateTime]::UtcNow.AddSeconds(120)
  do {
    Start-Sleep -Milliseconds 300
    try { $dom = [IO.File]::ReadAllText($stdout) } catch [IO.IOException] { $dom = '' }
  } until ($dom.Contains('</html>') -or [DateTime]::UtcNow -gt $deadline)
  $match = [regex]::Match($dom,'<pre id="scene-check-results">(.*?)</pre>','Singleline')
  if (!$match.Success) { throw "Browser checks did not complete. Logs: $temp" }
  $report = [System.Net.WebUtility]::HtmlDecode($match.Groups[1].Value) | ConvertFrom-Json
  foreach ($result in $report.results) { Write-Output ("[$size] " + $(if($result.pass){'PASS'}else{'FAIL'}) + ' ' + $result.name) }
  foreach ($capture in $report.captures) {
    $path = Join-Path $temp ($size.Replace(',','-') + '-' + $capture.name + '.png')
    [IO.File]::WriteAllBytes($path,[Convert]::FromBase64String(($capture.image -split ',')[1]))
  }
  if (@($report.results | Where-Object { !$_.pass }).Count) { throw "Scene assertions failed. Screenshots: $temp" }
}
Write-Output "Browser checks passed. Screenshots: $temp"
