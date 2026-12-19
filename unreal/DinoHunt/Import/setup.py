"""Run once from the Unreal Editor Python console."""
from pathlib import Path
import unreal as u
root=Path(u.Paths.convert_relative_path_to_full(u.Paths.project_dir()))/'Import'
out='/Game/Generated'
lib=u.EditorAssetLibrary
lib.make_directory(out)
tools=u.AssetToolsHelpers.get_asset_tools()
tasks=[]
art = root.parents[2] / 'godot' / 'art'
foliage = [root / name if (root / name).exists() else art / name for name in ('flora2.png','flora3.png')]
for f in [*root.glob('*.jpg'), *root.glob('*.wav'), *foliage]:
    if f.suffix not in ['.jpg','.wav','.png']:continue
    task=u.AssetImportTask()
    for k,v in dict(filename=str(f),destination_path=out,automated=True,replace_existing=True,save=True).items():
        task.set_editor_property(k,v)
    tasks.append(task)
tools.import_asset_tasks(tasks)
edit=u.MaterialEditingLibrary
for name,image,scale in [('Hide','skin',1.0),('Earth','soil',24.0),('Trees','flora2',1.0),('Ferns','flora3',1.0)]:
    path=out+'/'+name
    if lib.does_asset_exist(path):continue
    tex=lib.load_asset(out+'/'+image)
    if not tex:raise RuntimeError('Missing texture '+image)
    mat=tools.create_asset(name,out,u.Material,u.MaterialFactoryNew())
    mat.set_editor_property('two_sided',True)
    sample=edit.create_material_expression(mat,u.MaterialExpressionTextureSample,-510,0)
    sample.set_editor_property('texture',tex)
    uv=edit.create_material_expression(mat,u.MaterialExpressionTextureCoordinate,-780,0)
    uv.set_editor_property('u_tiling',scale)
    uv.set_editor_property('v_tiling',scale)
    edit.connect_material_expressions(uv,'',sample,'UVs')
    if name in ('Trees','Ferns'):
        mat.set_editor_property('blend_mode',u.BlendMode.BLEND_MASKED)
        edit.connect_material_property(sample,'A',u.MaterialProperty.MP_OPACITY_MASK)
    if name=='Hide':
        tint=edit.create_material_expression(mat,u.MaterialExpressionVertexColor,-530,300)
        mul=edit.create_material_expression(mat,u.MaterialExpressionMultiply,-210,0)
        edit.connect_material_expressions(tint,'RGB',mul,'A')
        edit.connect_material_expressions(sample,'RGB',mul,'B')
        edit.connect_material_property(mul,'',u.MaterialProperty.MP_BASE_COLOR)
    else:edit.connect_material_property(sample,'RGB',u.MaterialProperty.MP_BASE_COLOR)
    edit.recompile_material(mat)
    lib.save_loaded_asset(mat)
lib.save_directory(out)
