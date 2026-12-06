DROP-IN MODEL SWAP GUIDE / دليل تبديل النماذج
================================================

ENGLISH
-------
1. Put your model file (.glb or .gltf + its textures) into one of these folders:
   assets/models/drop_in/dante/                -> Dante body
   assets/models/drop_in/weapons/sword/        -> Rebellion / Devil Sword
   assets/models/drop_in/enemies/empusa/       -> Empusa enemy
   assets/models/drop_in/enemies/hell_caina/   -> Hell Caina enemy
   assets/models/drop_in/enemies/proto_angelo/ -> Proto Angelo enemy
2. Let Godot import it:
   godot_console.exe --headless --path . --import
3. Run the auto-swapper:
   godot_console.exe --headless --path . --script res://scripts/tools/auto_swap_dropin_models.gd
4. The script backs up the original scene to <scene>.bak (only once), normalizes the model
   height, puts the feet at Y = 0, and replaces the active model inside the prefab.
   It also creates RightHand / LeftHand / BackHolster socket nodes on the matching bones
   when those bones exist.
5. If something breaks, restore the .bak file.

Notes:
- Only one file per slot is used (the newest .glb/.gltf).
- The model keeps its own materials and its own animations (if it has an AnimationPlayer).
- Dante's controller, camera, combat and the enemy AI are NOT modified.
- Rigs with standard bone names (Hips/Pelvis, Spine, Chest, Head, Left/RightUpperArm,
  Left/RightUpperLeg ...) map best.

ARABIC / العربية
----------------
1. ضع ملف النموذج (.glb أو .gltf مع textures) في أحد المجلدات أعلاه.
2. استورد الملف: godot_console.exe --headless --path . --import
3. شغّل سكربت التبديل التلقائي:
   godot_console.exe --headless --path . --script res://scripts/tools/auto_swap_dropin_models.gd
4. يقوم السكربت بنسخة احتياطية (‎.bak) للمشهد الأصلي مرة واحدة، ويوحّد ارتفاع النموذج،
   ويضع القدمين على Y = 0، ويستبدل النموذج داخل الـ prefab مع إنشاء عقد الأسلحة
   (RightHand / LeftHand / BackHolster) على العظام المطابقة.
5. للتراجع عن التبديل استعد ملف الـ ‎.bak.
ملاحظة: التحكم والكاميرا والقتال وذكاء الأعداء لا تتأثر بالتبديل.
