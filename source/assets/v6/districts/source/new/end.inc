def make(district,quick=False):
    global zone,sea,mats,g,art,markers,models,totals,rng,R,choice,pal,lamp
    zone=district
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.preferences.filepaths.save_version=0
    scene=bpy.context.scene
    scene.unit_settings.system='METRIC';scene.unit_settings.scale_length=1.
    models=bpy.data.collections.new('01 · YANHUI | '+zone)
    markers=bpy.data.collections.new('02 · Collision survey | Locked')
    scene.collection.children.link(models);scene.collection.children.link(markers)
    sea,pal,lamp={
        'silverline':(-97.,['698797','CEDADE','E47A39','D9E6EC'],'frost'),
        'glasssea':(-5.8,['304761','7899C5','E5AC70','B49AF2'],'frost'),
        'relay':(-23.,['3A5159','8C9B9F','EBAC55','D7B77D'],'filament'),
        'northbank':(-14.,['53797D','BE9568','F2BD59','58847E'],'filament')
        }[zone]
    totals=[0,0];mats={};g=None;rng=random.Random(14920+len(zone))
    R=rng.uniform;choice=rng.choice
    with tempfile.TemporaryDirectory() as td:
        art=plates.make(zone,Path(td))
        terrain()
        course()
        if not quick:globals()[zone]()
        else:
            layer('test')
            tide(sea)
            sign(0,9,3.8,5.6,1.4,1)
        g.finish()
        scene.world=bpy.data.worlds.new('Blue hour')
        scene.world.color=(.38,.46,.59)
        scene.view_settings.view_transform='AgX'
        scene.view_settings.look='AgX - Medium High Contrast'
        # Editor helpers only. The in-game weather and camera belong to the episode.
        sun_data=bpy.data.lights.new('Golden hour',type='SUN');sun_data.energy=2.55
        sun=bpy.data.objects.new('Art light · preview only',sun_data)
        scene.collection.objects.link(sun);sun.rotation_euler=(radians(43),radians(17),radians(-35))
        camera=bpy.data.cameras.new('Embankment 23mm');camera.lens=23.
        cam=bpy.data.objects.new('Opening shot · preview only',camera)
        scene.collection.objects.link(cam);cam.location=(.25,-5.2,2.8)
        cam.rotation_euler=(V((0,24,1.9))-cam.location).to_track_quat('-Z','Y').to_euler()
        scene.camera=cam
        scene.render.resolution_x=1600;scene.render.resolution_y=900
        for area in bpy.context.screen.areas:
            if area.type=='VIEW_3D':
                view=area.spaces.active;view.overlay.show_extras=False
                v3=view.region_3d;v3.view_location=(0,40,1.8);v3.view_distance=34.
                v3.view_rotation=(V((0,1,-.31))).to_track_quat('-Z','Y')
                view.shading.color_type='VERTEX';view.clip_end=1400
        if not quick:bpy.ops.wm.save_as_mainfile(filepath=str(BASE/(zone+'.blend')),compress=True)
        # Avoid half-written assets during concurrent game imports.
        export=Path(td)/(zone+'.glb')
        bpy.ops.export_scene.gltf(filepath=str(export),export_format='GLB',export_materials='EXPORT',
                export_animations=False,export_yup=True,export_vertex_color='ACTIVE',export_texcoords=True,
                export_tangents=False,export_normals=True,export_cameras=False,export_lights=False,
                export_extras=False,export_force_sampling=False,export_image_format='AUTO')
        target=OUT/(zone+'.glb') if not quick else Path('/tmp')/(zone+'_smoke.glb')
        import shutil
        stage=target.with_suffix('.partial')
        shutil.copyfile(export,stage)
        stage.replace(target)
        print('YANHUI',zone,'tris',totals[0],'COL',totals[1],'size',target.stat().st_size,flush=True)
args=sys.argv[sys.argv.index('--')+1:] if '--' in sys.argv else []
for district in ([z for z in args if z!='quick'] or ['silverline','glasssea','relay','northbank']):
    make(district,'quick' in args)
