
{}
  :about "|Machine-generated snapshot. Do not edit directly — changes will be overwritten. Use `calcit query` to inspect and `calcit edit`/`calcit tree` to modify. Run `calcit docs agents --contract` before mutations; use `--full` for first orientation or changed contract digest. Manual edits must follow format and schema conventions, then run `calcit edit format`."
  :package |triadica
  :entries $ {} $ :default
    {} (:init-fn 'triadica.app.main/main!) (:reload-fn 'triadica.app.main/reload!) (:target :browser)
      :modules $ []
  :files $ {}
    'triadica.alias $ %{} 'FileEntry
      :defs $ {}
        'ObjectSpec $ %{} 'CodeEntry
          :code $ quote $ defstruct ObjectSpec (:draw-mode Tag) (:vertex-shader String) (:fragment-shader String)
            :points $ Option $ List (List Number)
            :indices $ Option $ List Number
            :attributes $ Option $ Map Tag (List Number)
            :packed-attrs $ Option PackedTree
            :get-uniforms $ Option $ Fn (-> JsObject) (:features :js-ffi)
            :hit-region $ Option HitRegion
          :schema $ quote StructDef
        'PackedTree $ %{} 'CodeEntry
          :code $ quote $ defunion PackedTree (Map Tag PackedValue) (List PackedTree)
          :schema $ quote UnionDef
        'PackedValue $ %{} 'CodeEntry
          :doc "|One attribute value in `:packed-attrs`: a scalar, or a vector of 1 to 3 numbers."
          :code $ quote $ defunion PackedValue Number (List Number)
          :schema $ quote UnionDef
        'build-packed-attrs $ %{} 'CodeEntry
          :code $ quote $ defn build-packed-attrs (data collect!)
            match data
              (List items)
                &doseq (item items) (build-packed-attrs item collect!)
              (Map attrs) (collect! attrs)
            , &unit
          :schema $ quote $ Fn PackedTree
            Fn (Map Tag PackedValue) (-> Unit)
            -> Unit
        'count-packed-tree $ %{} 'CodeEntry
          :code $ quote $ defn count-packed-tree (tree)
            match tree
              (List xs)
                foldl xs 0 $ fn (acc item)
                  + acc $ count-packed-tree item
              (Map _m) 1
          :schema $ quote $ Fn PackedTree (-> Number)
        'decode-packed-value $ %{} 'CodeEntry
          :doc "|Decode a raw `:packed-attrs` value into PackedValue, raising with the attribute name when it is neither a Number nor a List of Numbers."
          :code $ quote $ defn decode-packed-value (name raw)
            match (try-decode-map-as raw triadica.alias/PackedValue)
              (:ok value) value
              (:err message)
                raise $ str "|unknown packed attribute value for " name "|: " message
          :schema $ quote $ Fn Tag T (-> PackedValue) (:generics T)
        'group $ %{} 'CodeEntry
          :code $ quote $ defmacro group (options & children)
            quasiquote $ SceneTree :group $ [] ~@children
          :schema $ quote $ Macro Syntax (& Syntax)
            -> $ Expr SceneTree
        'object $ %{} 'CodeEntry
          :code $ quote $ defn object (spec)
            let
                reflect $ js-cast js/Reflect 'triadica.core/JsReflectHost
                primitives $ js-cast twgl/primitives 'triadica.core/TwglPrimitivesHost
                arrays $ let
                    ret $ calcit.js/&js-object
                    position-key |position
                    indices-key |indices
                  match (:points spec)
                    (:some points)
                      .set-key! reflect ret position-key $ create-attribute-array points
                    (:none) &unit
                  match (:indices spec)
                    (:some ys)
                      .set-key! reflect ret indices-key $ js-ffi.contract/expect-object |indices $ calcit.js/to-js-data ys
                        {} $ :js-array true
                    (:none) &unit
                  match (:attributes spec)
                    (:some attrs)
                      if-not (empty? attrs)
                        &doseq
                          pair $ to-pairs attrs
                          let[] (key values) pair $ .set-key! reflect ret (to-string key) (create-scalar-attribute-array values)
                    (:none) &unit
                  , ret
              match (:packed-attrs spec)
                (:some packed)
                  let
                      size $ count-packed-tree packed
                    when (> size 0)
                      let
                          ret $ calcit.js/&js-object
                          g0 $ peek-packed-attrs packed
                          names $ keys g0
                          counter $ ref 0
                          widths $ foldl (to-pairs g0) ({})
                            fn (acc pair)
                              let[] (name val) pair $ assoc acc name $ packed-width val
                        &doseq
                          pair $ to-pairs widths
                          let[] (name width) pair $ .set-key! reflect ret (to-string name) (.create-augmented-typed-array primitives width size)
                        build-packed-attrs packed $ fn (info)
                          let
                              idx @counter
                            swap! counter inc
                            &doseq (name names)
                              match (get info name)
                                (:some value)
                                  let
                                      target $ triadica.core/host-object-field |packed.attribute ret $ to-string name
                                      width $ .unwrap-or (get widths name) 0
                                    when
                                      not= width $ packed-width value
                                      raise |inconsistent-packed-attribute-width
                                    match value
                                      (Number n) (.set-index! reflect target idx n)
                                      (List components)
                                        if
                                          and (>= width 1) (<= width 3)
                                          map-indexed components $ fn (component-index component)
                                            .set-index! reflect target
                                              + (* idx width) component-index
                                              , component
                                          js/console.log |Unknown-data-to-build: name components
                                (:none) (raise |missing-packed-attribute)
                          , &unit
                        js/Object.assign arrays ret
                      , &unit
                (:none) &unit
              SceneTree :object $ SceneObject :draw-mode (:draw-mode spec) :vertex-shader (:vertex-shader spec) :fragment-shader (:fragment-shader spec) :arrays (Some arrays) :get-uniforms (:get-uniforms spec) :hit-region $ :hit-region spec
          :schema $ quote $ Fn ObjectSpec (-> SceneTree) (:features :js-ffi)
        'object-spec $ %{} 'CodeEntry
          :code $ quote $ defn object-spec (draw-mode vertex-shader fragment-shader)
            ObjectSpec :draw-mode draw-mode :vertex-shader vertex-shader :fragment-shader fragment-shader :points None :indices None :attributes None :packed-attrs None :get-uniforms None :hit-region None
          :schema $ quote $ Fn Tag String String (-> ObjectSpec)
        'packed-width $ %{} 'CodeEntry
          :doc "|Number of floats one PackedValue occupies in the typed array."
          :code $ quote $ defn packed-width (value)
            match value
              (Number _n) 1
              (List xs) (.len xs)
          :schema $ quote $ Fn PackedValue (-> Number)
        'peek-packed-attrs $ %{} 'CodeEntry
          :code $ quote $ defn peek-packed-attrs (packed-attrs)
            match packed-attrs
              (List items)
                match (nth items 0)
                  (:some item) (recur item)
                  (:none) ({})
              (Map attrs) attrs
          :schema $ quote $ Fn PackedTree
            -> $ Map Tag PackedValue
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.alias $ :require (|twgl.js :as twgl)
          triadica.core :refer $ create-attribute-array create-scalar-attribute-array count-recursive *local-array-counter
          triadica.global :refer $ SceneTree SceneObject HitRegion
    'triadica.app.comp.branches $ %{} 'FileEntry
      :defs $ {}
        'BranchInfo $ %{} 'CodeEntry
          :code $ quote $ defstruct BranchInfo
            :position $ List Number
            :length Number
            :forward $ List Number
            :upward $ List Number
          :schema $ quote StructDef
        'BranchMesh $ %{} 'CodeEntry
          :code $ quote $ defunion BranchMesh (Map Tag triadica.alias/PackedValue) (List BranchMesh)
          :schema $ quote UnionDef
        'BranchState $ %{} 'CodeEntry
          :code $ quote $ defstruct BranchState (:angle Number)
          :schema $ quote StructDef
        'build-multiple-path $ %{} 'CodeEntry
          :code $ quote $ defn build-multiple-path (max-level parts info)
            let
                position $ :position info
                length $ :length info
                forward $ :forward info
                upward $ :upward info
                rightward $ v-cross forward upward
                regress 0.38
                delta-angle $ / (* 2 &PI) parts
                branch-angle 1.57
                color-index max-level
                main-branch $ assert-type
                  []
                    {} (:color_index color-index) (:position position)
                    {} (:color_index color-index)
                      :position $ &v+ position $ v-scale forward length
                  List BranchMesh
                side-branches $ ->
                  range 1 $ inc parts
                  map $ fn (n)
                    let
                        base $ &v+ position $ v-scale forward length
                        alpha $ &* delta-angle n
                        side-base $ &v+
                          v-scale upward $ cos alpha
                          v-scale rightward $ sin alpha
                        side-length $ &* length regress
                        side-forward $ &v+
                          v-scale forward $ cos branch-angle
                          v-scale side-base $ sin branch-angle
                      assert-type
                        [] $ if (<= max-level 0)
                          assert-type ([]) (List BranchMesh)
                          build-multiple-path (dec max-level) parts $ BranchInfo :position base :length side-length :forward side-forward :upward $ v-normalize
                            &v- side-forward $ v-scale forward $ &/ 1 (cos branch-angle)
                        List BranchMesh
              assert-type ([] main-branch side-branches) (List BranchMesh)
          :schema $ quote $ Fn Number Number BranchInfo
            -> $ List BranchMesh
            :features :io :js-ffi
        'build-path $ %{} 'CodeEntry
          :code $ quote $ defn build-path (max-level branch-angle info)
            let
                position $ :position info
                length $ :length info
                forward $ :forward info
                upward $ :upward info
                rightward $ v-cross forward upward
                delta-angle 2.09
                regress 0.74
                segments 4
                main-branch $ assert-type
                  []
                    {} $ :position position
                    {} $ :position $ &v+ position (v-scale forward length)
                  List BranchMesh
                side-branches $ ->
                  range 1 $ inc segments
                  map $ fn (n)
                    let
                        base $ &v+ position $ v-scale forward
                          &* length $ &/ n segments
                        alpha $ &* delta-angle n
                        side-base $ &v+
                          v-scale upward $ cos alpha
                          v-scale rightward $ sin alpha
                        side-length $ &* (&* length regress)
                          &- 1 $ &* 0.16 $ dec n
                        side-forward $ &v+
                          v-scale forward $ cos branch-angle
                          v-scale side-base $ sin branch-angle
                        branch $ -> side-forward $ v-scale side-length
                      assert-type
                        []
                          {} $ :position base
                          {} $ :position $ &v+ base branch
                          if (<= max-level 0) ([])
                            build-path (dec max-level) branch-angle $ BranchInfo :position base :length side-length :forward side-forward :upward $ v-normalize
                              &v- side-forward $ v-scale forward $ &/ 1 (cos branch-angle)
                        List BranchMesh
              assert-type ([] main-branch side-branches) (List BranchMesh)
          :schema $ quote $ Fn Number Number BranchInfo
            -> $ List BranchMesh
            :features :io :js-ffi
        'comp-branches $ %{} 'CodeEntry
          :code $ quote $ defn comp-branches (states)
            let
                cursor $ :cursor states
                state $ match (:data states)
                  (:some boxed)
                    .unwrap-or (any:downcast boxed BranchState) (BranchState :angle 0.7)
                  (:none) (BranchState :angle 0.7)
                max-level 3
                branch-angle $ :angle state
              group ({})
                object $ ->
                  object-spec :lines (inline-shader |lines.vert) (inline-shader |lines.frag)
                  assoc :packed-attrs $ Some $ build-path max-level branch-angle
                    BranchInfo :position ([] 0 0 0) :length 800 :forward ([] 0 1 0) :upward $ [] 1 0 0
                comp-slider
                  slider-props $ [] 200 0 0
                  fn (data d!)
                    d! (DispatchOp :state cursor)
                      any:box $ BranchState :angle $ + branch-angle
                        * 0.001 $ .unwrap-or (nth data 0) 0
          :schema $ quote $ Fn StateTree (-> SceneTree) (:features :io :js-ffi :state)
        'comp-multiple-branches $ %{} 'CodeEntry
          :code $ quote $ defn comp-multiple-branches ()
            let
                max-level 6
                parts 8
              group ({})
                object $ ->
                  object-spec :lines (inline-shader |branches.vert) (inline-shader |branches.frag)
                  assoc :packed-attrs $ Some $ build-multiple-path max-level parts
                    BranchInfo :position ([] 0 -400 0) :length 400 :forward ([] 0 1 0) :upward $ [] 1 0 0
          :schema $ quote $ Fn (-> SceneTree) (:features :io :js-ffi)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.app.comp.branches $ :require
          triadica.alias :refer $ group object object-spec
          triadica.config :refer $ inline-shader
          triadica.comp.drag-point :refer $ comp-slider slider-props
          triadica.vector :refer $ &v+ v-scale v-cross &v- v-normalize
          triadica.core :refer $ dynamic-list-field dynamic-map-field dynamic-number-field
          triadica.global :refer $ SceneTree StateTree DispatchOp
    'triadica.app.comp.fireworks $ %{} 'FileEntry
      :defs $ {}
        'build-firework $ %{} 'CodeEntry
          :code $ quote $ defn build-firework (center r0 size seconds)
            let
                angle0 $ / &PI size
              -> (range size)
                map $ fn (i)
                  let
                      rx-delta $ sin $ * i angle0
                      rx $ * r0 rx-delta
                      ry $ * r0 $ cos (* i angle0)
                      ball-size $ ceil $ + 0.2 (* rx-delta rx-delta size)
                      angle1 $ / (* 2 &PI) ball-size
                    -> (range ball-size)
                      map $ fn (j)
                        fn-type $ Fn Number $ ->
                          List $ Map Tag PackedValue
                        let
                            v0 $ []
                              * rx $ cos $ * j angle1
                              , ry $ * rx
                                sin $ * j angle1
                          []
                            {} (:velocity v0) (:center center) (:index 0) (:duration seconds)
                            {} (:velocity v0) (:center center) (:index 1) (:duration seconds)
                            {} (:velocity v0) (:center center) (:index 2) (:duration seconds)
          :schema $ quote $ Fn (List Number) Number Number Number
            -> $ List $ List
              List $ Map Tag PackedValue
            :features :js-ffi
        'calc-parabola $ %{} 'CodeEntry
          :code $ quote $ defn calc-parabola (v0 t)
            &v+
              v-scale ([] 0 -4 0)
                * 0.5 $ * t t
              v-scale v0 t
          :schema $ quote $ Fn (List Number) Number
            -> $ List Number
        'comp-bunch-fireworks $ %{} 'CodeEntry
          :code $ quote $ defn comp-bunch-fireworks ()
            let
                hexagon-shape $ [] 0 1 2 0 2 3 0 3 4 0 4 5
                seed 0.3
              object $ ->
                object-spec :triangles (inline-shader |bunch-fireworks.vert) (inline-shader |bunch-fireworks.frag)
                assoc :packed-attrs $ Some $ -> (range 40)
                  map $ fn (firework-idx)
                    -> (fibo-grid-range 120)
                      map $ fn (v)
                        fn-type $ Fn (List Number)
                          -> $ List Number
                          :features :js-ffi
                        &v+ v $ [] (rand-shift-num 0 seed) (rand-shift-num 0 seed) (rand-shift-num 0 seed)
                      map-indexed $ fn (bunch-idx direction)
                        -> (range 30)
                          map $ fn (spark-idx)
                            map hexagon-shape $ fn (hex-idx)
                              assert-type
                                {} (:firework_idx firework-idx) (:bunch_idx bunch-idx) (:direction direction) (:hex_idx hex-idx) (:spark_idx spark-idx)
                                Map Tag PackedValue
                assoc :get-uniforms $ Some $ fn ()
                  calcit.js/&js-object :time $ performance-now
          :schema $ quote $ Fn (-> SceneTree) (:features :js-ffi)
        'comp-fireworks $ %{} 'CodeEntry
          :code $ quote $ defn comp-fireworks ()
            object $ ->
              object-spec :triangles (inline-shader |fireworks.vert) (inline-shader |fireworks.frag)
              assoc :packed-attrs $ Some $ -> (range 60)
                map $ fn (i)
                  fn-type $ Fn Number
                    -> $ List $ List
                      List $ Map Tag PackedValue
                    :features :js-ffi
                  build-firework
                    [] (rand-between-num -2000 2000) (rand-between-num -60 60) (rand-between-num -2000 2000)
                    noted r $ rand-between-num 20 200
                    noted size $ rand-between-num 8 32
                    noted seconds $ rand-between-num 6 12
              assoc :get-uniforms $ Some $ fn ()
                calcit.js/&js-object :time $ &* 0.001 $ performance-now
          :schema $ quote $ Fn (-> SceneTree) (:features :js-ffi)
        'comp-fountain $ %{} 'CodeEntry
          :code $ quote $ defn comp-fountain ()
            object $ ->
              object-spec :triangles (inline-shader |fountain.vert) (inline-shader |fountain.frag)
              assoc :packed-attrs $ Some $ -> (grid-n 8)
                filter $ fn (xy)
                  <=
                    +
                      pow
                        .unwrap-or (nth xy 0) 0
                        , 2
                      pow
                        .unwrap-or (nth xy 1) 0
                        , 2
                    , 49
                map $ fn (xy)
                  -> (range 30)
                    map $ fn (phase)
                      let
                          data $ assert-type
                            {}
                              :position $ []
                                .unwrap-or (nth xy 0) 0
                                , 30 $ .unwrap-or (nth xy 1) 0
                              :phase phase
                            Map Tag PackedValue
                        map
                          [] 0 1 2 0 2 3 0 3 4 0 4 1
                          fn (d) (assoc data :pointer d)
              assoc :get-uniforms $ Some $ fn ()
                calcit.js/&js-object :time $ &* 0.1 $ performance-now
          :schema $ quote $ Fn (-> SceneTree) (:features :js-ffi)
        'comp-sparklers $ %{} 'CodeEntry
          :code $ quote $ defn comp-sparklers ()
            object $ ->
              object-spec :triangles (inline-shader |sparklers.vert) (inline-shader |sparklers.frag)
              assoc :packed-attrs $ Some $ assert-type
                -> (range 200)
                  map $ fn (i)
                    fn-type $ Fn Number $ -> PackedTree
                    []
                      assert-type
                        []
                          {} (:lv1 i) (:lv2 0) (:index 0) (:kind 0)
                          {} (:lv1 i) (:lv2 0) (:index 1) (:kind 0)
                          {} (:lv1 i) (:lv2 0) (:index 2) (:kind 0)
                        , PackedTree
                      assert-type
                        -> (range 80)
                          map $ fn (j)
                            []
                              {} (:lv1 i) (:lv2 j) (:index 0) (:kind 1)
                              {} (:lv1 i) (:lv2 j) (:index 1) (:kind 1)
                              {} (:lv1 i) (:lv2 j) (:index 2) (:kind 1)
                        , PackedTree
                , PackedTree
              assoc :get-uniforms $ Some $ fn ()
                calcit.js/&js-object :time $ &* 0.00737 $ performance-now
          :schema $ quote $ Fn (-> SceneTree) (:features :js-ffi)
        'grid-n $ %{} 'CodeEntry
          :code $ quote $ defn grid-n (n)
            ->
              range
                inc $ negate n
                , n
              mapcat $ fn (idx)
                fn-type $ Fn Number $ ->
                  List $ List Number
                ->
                  range
                    inc $ negate n
                    , n
                  map $ fn (y-idx) ([] idx y-idx)
          :schema $ quote $ Fn Number
            -> $ List $ List Number
        'rand-between-num $ %{} 'CodeEntry
          :code $ quote $ defn rand-between-num (low high)
            let
                f $ js-cast rand_between $ Fn Number Number (-> Number) (:features :js-ffi)
              f low high
          :schema $ quote $ Fn Number Number (-> Number) (:features :js-ffi)
        'rand-shift-num $ %{} 'CodeEntry
          :code $ quote $ defn rand-shift-num (base spread)
            let
                f $ js-cast rand_shift $ Fn Number Number (-> Number) (:features :js-ffi)
              f base spread
          :schema $ quote $ Fn Number Number (-> Number) (:features :js-ffi)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.app.comp.fireworks $ :require
          triadica.core :refer $ count-recursive
          triadica.config :refer $ inline-shader
          triadica.alias :refer $ object group object-spec PackedValue PackedTree
          triadica.math :refer $ fibo-grid-range fibo-grid-n
          triadica.comp.bunch :refer $ comp-bunch
          |@calcit/std :refer $ rand_between rand rand_shift
          js-ffi.shared :refer $ performance-now
          triadica.vector :refer $ &v+ v-scale
          triadica.global :refer $ SceneTree
    'triadica.app.comp.lamps $ %{} 'FileEntry
      :defs $ {}
        'PetalField $ %{} 'CodeEntry
          :code $ quote $ defunion PetalField Number (List Number)
          :schema $ quote UnionDef
        'comp-lamps $ %{} 'CodeEntry
          :code $ quote $ defn comp-lamps ()
            let
                r-top 36
                r-bottom 48
                h 100
                angle0 $ * 0.25 &PI
                item-count 30
                grid $ -> (range item-count)
                  mapcat $ fn (i)
                    fn-type $ Fn Number $ ->
                      List $ List Number
                    -> (range 4)
                      mapcat $ fn (k)
                        fn-type $ Fn Number $ ->
                          List $ List Number
                        -> (range item-count)
                          map $ fn (j) ([] i k j)
              object $ ->
                object-spec :triangles (inline-shader |lamps.vert) (inline-shader |lamps.frag)
                assoc :get-uniforms $ Some $ fn ()
                  calcit.js/&js-object :time $ &* 0.0001 $ performance-now
                assoc :packed-attrs $ Some $ -> grid
                  map $ fn (position)
                    let
                        base $ v-scale position 600
                      []
                        -> (range 8)
                          map $ fn (i)
                            let
                                i' $ inc i
                                p0 $ &v+ base $ []
                                  * r-bottom $ cos $ * i angle0
                                  , 0
                                    * r-bottom $ sin $ * i angle0
                                p1 $ &v+ base $ []
                                  * r-bottom $ cos $ * i' angle0
                                  , 0
                                    * r-bottom $ sin $ * i' angle0
                                p2 $ &v+ base $ []
                                  * r-top $ cos $ * i angle0
                                  , h
                                    * r-top $ sin $ * i angle0
                                p3 $ &v+ base $ []
                                  * r-top $ cos $ * i' angle0
                                  , h
                                    * r-top $ sin $ * i' angle0
                              []
                                {} (:position p0) (:center base)
                                {} (:position p1) (:center base)
                                {} (:position p2) (:center base)
                                {} (:position p1) (:center base)
                                {} (:position p3) (:center base)
                                {} (:position p2) (:center base)
                        -> (range 6)
                          map $ fn (i)
                            []
                              {} (:center base)
                                :position $ &v+ base $ []
                                  * r-top $ cos 0
                                  , h
                                    * r-top $ sin 0
                              {} (:center base)
                                :position $ &v+ base $ []
                                  * r-top $ cos $ * (inc i) angle0
                                  , h
                                    * r-top $ sin $ * (inc i) angle0
                              {} (:center base)
                                :position $ &v+ base $ []
                                  * r-top $ cos $ * (+ 2 i) angle0
                                  , h
                                    * r-top $ sin $ * (+ 2 i) angle0
          :schema $ quote $ Fn (-> SceneTree) (:features :js-ffi)
        'comp-lotus $ %{} 'CodeEntry
          :code $ quote $ defn comp-lotus ()
            group ({})
              object $ ->
                object-spec :triangles (inline-shader |lotus.vert) (inline-shader |lotus.frag)
                assoc :packed-attrs $ Some $ [] (render-petals 200 80 120 12 0) (render-petals 160 80 160 8 0.36) (render-petals 80 120 120 6 0.6)
              comp-pistil
          :schema $ quote $ Fn (-> SceneTree) (:features :js-ffi)
        'comp-pistil $ %{} 'CodeEntry
          :code $ quote $ defn comp-pistil ()
            object $ ->
              object-spec :lines (inline-shader |lotus-pistil.vert) (inline-shader |lotus-pistil.frag)
              assoc :packed-attrs $ Some $ -> (range-balanced 20)
                filter $ fn (xy)
                  < (xy-length xy) 20
                map $ fn (xy)
                  let[] (x y) xy $ []
                    {}
                      :position $ v-scale ([] x 0 y) 0.7
                      :xy $ [] x y
                    {}
                      :position $ v-scale ([] x 20 y) 2.4
                      :xy $ [] x y
          :schema $ quote $ Fn (-> SceneTree) (:features :js-ffi)
        'comp-rose $ %{} 'CodeEntry
          :code $ quote $ defn comp-rose ()
            group ({})
              object $ ->
                object-spec :triangles (inline-shader |rose.vert) (inline-shader |rose.frag)
                assoc :packed-attrs $ Some $ let
                    petal-size 16
                  -> (range petal-size) (map render-rose-petal)
                assoc :get-uniforms $ Some $ fn ()
                  calcit.js/&js-object :time $ &* 0.001 $ performance-now
              object $ ->
                object-spec :triangles (inline-shader |rose-stem.vert) (inline-shader |rose-stem.frag)
                assoc :packed-attrs $ Some $ let
                    nodes $ [] ([] 0 0 0) ([] 11 -40 -11) ([] 20 -120 0) ([] 0 -180 -10) ([] -18 -240 2) ([] 18 -340 2) ([] 0 -400 0)
                    ring-size 8
                    d 5
                  ->
                    range $ dec $ .len nodes
                    map $ fn (idx)
                      -> (range ring-size)
                        map $ fn (ring-idx)
                          let
                              p $ .unwrap-or (nth nodes idx) ([] 0 0 0)
                              p-next $ .unwrap-or
                                nth nodes $ + idx 1
                                [] 0 0 0
                              radian $ / (* 2 &PI ring-idx) ring-size
                              radian-next $ /
                                * 2 &PI $ inc ring-idx
                                , ring-size
                              p0 $ v+ p $ []
                                * d $ cos radian
                                , 0
                                  * d $ sin radian
                              p1 $ v+ p $ []
                                * d $ cos radian-next
                                , 0
                                  * d $ sin radian-next
                              p2 $ v+ p-next $ []
                                * d $ cos radian
                                , 0
                                  * d $ sin radian
                              p3 $ v+ p-next $ []
                                * d $ cos radian-next
                                , 0
                                  * d $ sin radian-next
                            []
                              {} $ :position p0
                              {} $ :position p1
                              {} $ :position p2
                              {} $ :position p2
                              {} $ :position p1
                              {} $ :position p3
          :schema $ quote $ Fn (-> SceneTree) (:features :io :js-ffi)
        'f-drop $ %{} 'CodeEntry
          :code $ quote $ defn f-drop (x r)
            * r $ - (pow x 2) 1
          :schema $ quote $ Fn Number Number (-> Number)
        'f-petal $ %{} 'CodeEntry
          :code $ quote $ defn f-petal (t r)
            * r $ - t $ pow t 2
          :schema $ quote $ Fn Number Number (-> Number)
        'f-top-bend $ %{} 'CodeEntry
          :code $ quote $ defn f-top-bend (ratio)
            let
                v $ - ratio 0.7
              if (> v 0)
                * v $ pow (+ v 1) 0.3
                , 0
          :schema $ quote $ Fn Number (-> Number)
        'range-balanced $ %{} 'CodeEntry
          :code $ quote $ defn range-balanced (x)
            let
                xs $ range (negate x) (inc x)
              -> xs $ mapcat $ fn (i)
                fn-type $ Fn Number $ ->
                  List $ List Number
                -> xs $ map $ fn (j) ([] j i)
          :schema $ quote $ Fn Number
            -> $ List $ List Number
        'render-petals $ %{} 'CodeEntry
          :code $ quote $ defn render-petals (r down thick tile-size phi)
            -> (range 8)
              map $ fn (idx)
                let
                    angle $ + (* idx 0.8) phi
                    seg 10
                    out 0.1
                    r-vec $ []
                      * r $ cos angle
                      , thick $ * r (sin angle)
                  -> (range seg)
                    map $ fn (si)
                      let
                          s-ratio $ / si seg
                          side 8
                        ->
                          range (negate side) side
                          map $ fn (di)
                            fn-type $ Fn Number $ ->
                              List $ Map Tag PetalField
                            let
                                angle-perp $ + angle $ * 0.5 &PI
                                dr $ * di tile-size
                                w-ratio $ / di side
                                dw $ []
                                  * dr $ cos angle-perp
                                  * down $ f-drop w-ratio 1
                                  * dr $ sin angle-perp
                                p1 $ let
                                    t0 $ &let
                                      t $ / si seg
                                      f-petal t 2
                                  v+ (v-scale dw t0)
                                    v-scale r-vec $ + out $ / si seg
                                p2 $ let
                                    t1 $ &let
                                      t $ / (inc si) seg
                                      f-petal t 2
                                  v+ (v-scale dw t1)
                                    v-scale r-vec $ + out $ / (inc si) seg
                                p3 $ let
                                    dr $ * (inc di) tile-size
                                    w-ratio $ / (inc di) side
                                    dw $ []
                                      * dr $ cos angle-perp
                                      * down $ f-drop w-ratio 1
                                      * dr $ sin angle-perp
                                    t0 $ &let
                                      t $ / si seg
                                      f-petal t 2
                                  v+ (v-scale dw t0)
                                    v-scale r-vec $ + out $ / si seg
                                p4 $ let
                                    dr $ * (inc di) tile-size
                                    w-ratio $ / (inc di) side
                                    dw $ []
                                      * dr $ cos angle-perp
                                      * down $ f-drop w-ratio 1
                                      * dr $ sin angle-perp
                                    t1 $ &let
                                      t $ / (inc si) seg
                                      f-petal t 2
                                  v+ (v-scale dw t1)
                                    v-scale r-vec $ + out $ / (inc si) seg
                              []
                                {} (:position p1) (:di di)
                                {} (:position p2) (:di di)
                                {} (:position p3)
                                  :di $ inc di
                                {} (:position p3)
                                  :di $ inc di
                                {} (:position p4)
                                  :di $ inc di
                                {} (:position p2) (:di di)
          :schema $ quote $ Fn Number Number Number Number Number
            -> $ List $ List
              List $ List $ Map Tag PetalField
        'render-rose-petal $ %{} 'CodeEntry
          :code $ quote $ defn render-rose-petal (idx)
            let
                center-height $ + 100 $ * 2 idx
                center-radius $ + 60 $ * 8 idx
                center-y-radian $ - (* 0.5 &PI) (* idx 0.08)
                direction-radian $ + 2 $ * 18
                  js-ffi.contract/expect-number |js/Math.log $ js/Math.log $ + 8 idx
                patel-width-ratio $ + 0.7 $ * idx 0.08
                ring-size 8
                sector-size 8
                direction-vector $ []
                  * center-radius (cos direction-radian) (sin center-y-radian)
                  * -1 center-height $ cos center-y-radian
                  * center-radius (sin direction-radian) (sin center-y-radian)
                center-vector $ v+ ([] 0 center-height 0) direction-vector
                direction-radian-perp $ + direction-radian $ * 0.5 &PI
                radius-horizontal-perp $ v-scale
                  [] (cos direction-radian-perp) 0 $ sin direction-radian-perp
                  , patel-width-ratio
                up-vector $ v-normalize $ v-cross radius-horizontal-perp direction-vector
                direction-length $ v-length direction-vector
              ; js/console.log idx center-vector center-radius
              ; js/console.log up-vector
              -> (range ring-size)
                map $ fn (ring-idx)
                  -> (range sector-size)
                    map $ fn (sector-idx)
                      let
                          this-radian $ * center-y-radian $ / ring-idx ring-size
                          next-radian $ * center-y-radian $ / (inc ring-idx) ring-size
                          ring-radius $ * direction-length $ js-ffi.contract/expect-number |js/Math.tan (js/Math.tan this-radian)
                          ring-radius-next $ * direction-length $ js-ffi.contract/expect-number |js/Math.tan (js/Math.tan next-radian)
                          sector-radian $ * 2 &PI $ / sector-idx sector-size
                          sector-radian-next $ * 2 &PI $ / (inc sector-idx) sector-size
                          p0 $ let
                              ring-y-ratio $ * (/ ring-idx ring-size) (sin sector-radian)
                            v+ ([] 0 center-height 0)
                              v-scale
                                v+ direction-vector
                                  v-scale radius-horizontal-perp $ * ring-radius $ cos sector-radian
                                  v-scale up-vector $ * ring-radius $ sin sector-radian
                                cos this-radian
                              v-scale direction-vector $ f-top-bend ring-y-ratio
                          p1 $ let
                              ring-y-ratio $ * (/ ring-idx ring-size) (sin sector-radian-next)
                            v+ ([] 0 center-height 0)
                              v-scale
                                v+ direction-vector
                                  v-scale radius-horizontal-perp $ * ring-radius $ cos sector-radian-next
                                  v-scale up-vector $ * ring-radius $ sin sector-radian-next
                                cos this-radian
                              v-scale direction-vector $ f-top-bend ring-y-ratio
                          p2 $ let
                              ring-y-ratio $ *
                                / (inc ring-idx) ring-size
                                sin sector-radian
                            v+ ([] 0 center-height 0)
                              v-scale
                                v+ direction-vector
                                  v-scale radius-horizontal-perp $ * ring-radius-next $ cos sector-radian
                                  v-scale up-vector $ * ring-radius-next $ sin sector-radian
                                cos next-radian
                              v-scale direction-vector $ f-top-bend ring-y-ratio
                          p3 $ let
                              ring-y-ratio $ *
                                / (inc ring-idx) ring-size
                                sin sector-radian-next
                            v+ ([] 0 center-height 0)
                              v-scale
                                v+ direction-vector
                                  v-scale radius-horizontal-perp $ * ring-radius-next $ cos sector-radian-next
                                  v-scale up-vector $ * ring-radius-next $ sin sector-radian-next
                                cos next-radian
                              v-scale direction-vector $ f-top-bend ring-y-ratio
                        []
                          {} (:position p0) (:direction direction-vector)
                          {} (:position p1) (:direction direction-vector)
                          {} (:position p2) (:direction direction-vector)
                          {} (:position p2) (:direction direction-vector)
                          {} (:position p1) (:direction direction-vector)
                          {} (:position p3) (:direction direction-vector)
          :schema $ quote $ Fn Number
            -> $ List $ List
              List $ Map Tag $ List Number
            :features :io :js-ffi
        'xy-length $ %{} 'CodeEntry
          :code $ quote $ defn xy-length (xy)
            let[] (x y) xy $ sqrt $ + (pow x 2) (pow y 2)
          :schema $ quote $ Fn (List Number) (-> Number)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.app.comp.lamps $ :require
          triadica.config :refer $ inline-shader
          triadica.comp.axis :refer $ comp-axis
          triadica.alias :refer $ object group object-spec
          js-ffi.shared :refer $ performance-now
          triadica.vector :refer $ v-scale v+ &v+ v-cross v-length v-normalize
          triadica.global :refer $ SceneTree
    'triadica.app.comp.line-wave $ %{} 'FileEntry
      :defs $ {}
        'comp-line-wave $ %{} 'CodeEntry
          :code $ quote $ defn comp-line-wave ()
            let
                size 400000
              object $ ->
                object-spec :line-strip (inline-shader |line-wave.vert) (inline-shader |line-wave.frag)
                assoc :packed-attrs $ Some $ gen-lorenz-seq size 0.004 10 28 (/ 8 3) 40
          :schema $ quote $ Fn (-> SceneTree) (:features :js-ffi)
        'gen-lorenz-seq $ %{} 'CodeEntry
          :code $ quote $ defn gen-lorenz-seq (steps dt a b c scale)
            loop
                acc $ assert-type ([])
                  List $ Map Tag triadica.alias/PackedValue
                x 2
                y 3
                z 4
                n steps
              ; println |trace x y z n
              fn-type $ Fn
                List $ Map Tag triadica.alias/PackedValue
                , Number Number Number Number $ ->
                  List $ Map Tag triadica.alias/PackedValue
              if (&<= n 0) acc $ let
                  dx $ &* dt $ &* a (&- y x)
                  dy $ &* dt $ &-
                    &* x $ &- b z
                    , y
                  dz $ &* dt $ &- (&* x y) (&* c z)
                recur
                  conj acc $ assert-type
                    {}
                      :position $ v-scale ([] x y z) scale
                      :color_index $ - 1 $ / n steps
                    Map Tag triadica.alias/PackedValue
                  &+ x dx
                  &+ y dy
                  &+ z dz
                  dec n
          :schema $ quote $ Fn Number Number Number Number Number Number
            -> $ List $ Map Tag triadica.alias/PackedValue
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.app.comp.line-wave $ :require
          triadica.alias :refer $ group object object-spec
          triadica.config :refer $ inline-shader
          triadica.vector :refer $ v-scale
          triadica.global :refer $ SceneTree
    'triadica.app.container $ %{} 'FileEntry
      :defs $ {}
        'AppStore $ %{} 'CodeEntry
          :code $ quote $ defstruct AppStore (:v Number) (:tab Tag)
            :p1 $ List Number
            :states StateTree
          :schema $ quote StructDef
        'TabEntryValue $ %{} 'CodeEntry
          :code $ quote $ defunion TabEntryValue Tag (List Number)
          :schema $ quote UnionDef
        'comp-container $ %{} 'CodeEntry
          :code $ quote $ defn comp-container (store)
            let
                states $ :states store
              group ({})
                match (:tab store)
                  :axis $ comp-axis None
                  :cubes $ cubes-object
                  :spin-city $ group ({})
                    tiny-cube-object $ :v store
                    spin-city
                  :bg $ bg-object
                  :conch $ conch-object
                  :curve-ball $ curve-ball
                  :fiber-bending $ fiber-bending
                  :plate-bending $ plate-bending
                  :mushroom $ mushroom-object
                  :branches $ comp-branches $ >> states :branches
                  :multiple-branches $ comp-multiple-branches
                  :lamps $ comp-lamps
                  :line-wave $ comp-line-wave
                  :fireworks $ comp-fireworks
                  :fountain $ comp-fountain
                  :lotus $ comp-lotus
                  :rose $ comp-rose
                  :drag-point $ group ({})
                    comp-drag-point
                      assoc
                        drag-point-props $ :p1 store
                        , :ignore-moving? false
                      fn (p d!)
                        d! (DispatchOp :action :move-p1) (any:box p)
                    comp-button
                      ->
                        button-props $ [] 100 100 0
                        assoc :size 10
                        assoc :color $ [] 0.24 0.8 0.5
                      fn (e d!) (println |clicked) &unit
                  :stitch $ comp-stitch $ stitch-props ([] 0xf2dfea34 0xc3c4a59d 0x88737645)
                  :sparklers $ comp-sparklers
                  :tube $ comp-tube-demo
                  :strip-light $ comp-strip-light-demo
                  :segments $ comp-segments-demo
                  :segments-curves $ comp-segments-curves-demo
                  :bunch-fireworks $ comp-bunch-fireworks
                  _ $ do
                    println "|unknown tab" $ :tab store
                    comp-axis None
                if hide-tabs?
                  group $ {}
                  comp-tabs tab-entries
                    TabsProps :position ([] -40 0 0) :selected $ Some $ :tab store
                    fn (key d!)
                      d! (DispatchOp :action :tab-focus) (any:box key)
          :schema $ quote $ Fn AppStore (-> SceneTree) (:features :io :js-ffi :state)
        'comp-segments-curves-demo $ %{} 'CodeEntry
          :code $ quote $ defn comp-segments-curves-demo ()
            comp-segments-curves $ segments-curves-props $ -> (range 4)
              map $ fn (j)
                -> (range 400)
                  map $ fn (idx)
                    let
                        angle $ * idx 0.08
                        h $ * 0.1 idx
                        r 40
                      assert-type
                        {} $ :position $ []
                          + 100 (* j 40)
                            * r $ cos angle
                          , h
                            * r $ sin angle
                        Map Tag PackedValue
          :schema $ quote $ Fn (-> SceneTree) (:features :js-ffi)
        'comp-segments-demo $ %{} 'CodeEntry
          :code $ quote $ defn comp-segments-demo ()
            group ({})
              comp-segments $ ->
                segments-props $ SegmentTree :branch $ []
                  SegmentTree :branch $ []
                    SegmentTree :leaf $ SegmentLine :from ([] 0 0 0) :to ([] 0 100 0) :color-index None :width None
                    SegmentTree :leaf $ SegmentLine :from ([] 400 50 -20) :to ([] -10 300 40) :color-index None :width None
                    SegmentTree :leaf $ SegmentLine :from ([] 100 0 0) :to ([] 100 0 100) :color-index None :width None
                  SegmentTree :branch $ -> (fibo-grid-range 30)
                    map $ fn (p)
                      fn-type $ Fn (List Number) (-> SegmentTree)
                      SegmentTree :leaf $ SegmentLine :from ([] 0 0 0) :to (v-scale p 40) :color-index None :width None
                  SegmentTree :leaf $ SegmentLine :from ([] 0 100 0) :to
                    v+ ([] 0 100 0)
                      v-scale ([] -1 1 1) 120
                    , :color-index None :width $ Some 0.4
                  let
                      rotation $ rotate-3d-fn ([] 0 100 0) ([] -1 1 1) 0.04
                      p0 $ [] -20 80 80
                      p1 $ [] -40 180 60
                      p2 $ [] -60 280 40
                    SegmentTree :branch $ loop
                        acc $ assert-type ([]) (List SegmentTree)
                        a p0
                        b p1
                        c p2
                        n 160
                      fn-type $ Fn (List SegmentTree) (List Number) (List Number) (List Number) Number $ -> (List SegmentTree)
                      if (<= n 0) acc $ recur
                        conj acc $ SegmentTree :branch $ []
                          SegmentTree :leaf $ SegmentLine :from a :to b :color-index None :width None
                          SegmentTree :leaf $ SegmentLine :from b :to c :color-index None :width None
                        rotation a
                        rotation b
                        rotation c
                        dec n
                assoc :width $ Some 1
          :schema $ quote $ Fn (-> SceneTree) (:features :io :js-ffi)
        'comp-strip-light-demo $ %{} 'CodeEntry
          :code $ quote $ defn comp-strip-light-demo ()
            comp-strip-light $ ->
              strip-light-props $ let
                  size 120
                  scale 3200
                  points $ -> (range size)
                    map $ fn (idx)
                      v-scale
                        [] (rand-bothway) 0 $ rand-bothway
                        , scale
                  pairs $ ->
                    range $ dec size
                    map $ fn (idx)
                      StripEndpoints :from
                        .unwrap-or (nth points idx) ([] 0 0 0)
                        , :to $ .unwrap-or
                          nth points $ inc idx
                          [] 0 0 0
                , pairs
              assoc :dot-radius $ Some 4
              assoc :step $ Some 6
              assoc :offset $ Some 12
              assoc :gravity $ Some $ [] 0 -0.0008 0
              assoc :color $ Some $ [] 0.1 0.9 0.5
          :schema $ quote $ Fn (-> SceneTree) (:features :io :js-ffi)
        'comp-tube-demo $ %{} 'CodeEntry
          :code $ quote $ defn comp-tube-demo ()
            group ({})
              comp-tube $ ->
                tube-props $ CurveInput :multi $ -> (range 3)
                  map $ fn (xi)
                    -> (range 20)
                      map $ fn (idx)
                        let
                            angle $ * 0.04 idx
                            r 200
                          assert-type
                            {} $ :position $ []
                              * r $ cos angle
                              * r $ sin angle
                              + (* 40 xi) (* idx 0.6)
                            Map Tag PackedValue
                assoc :draw-mode $ Some :line-strip
                assoc :normal0 $ Some $ [] 1 0 0
              comp-brush $ ->
                brush-props $ CurveInput :multi $ -> (range 3)
                  map $ fn (xi)
                    -> (range 200)
                      map $ fn (idx)
                        let
                            angle $ * 0.06 idx
                            r 40
                          assert-type
                            {} $ :position $ []
                              + (* 80 xi)
                                * r $ cos angle
                              * r $ sin angle
                              * idx 0.6
                            Map Tag PackedValue
                assoc :draw-mode $ Some :line-strip
                assoc :brush $ Some $ [] 8 0
                assoc :brush1 $ Some $ [] 4 4
                assoc :brush2 $ Some $ [] 6 3
          :schema $ quote $ Fn (-> SceneTree) (:features :io :js-ffi)
        'rand-bothway $ %{} 'CodeEntry
          :code $ quote $ defn rand-bothway ()
            let
                a $ js-ffi.contract/expect-number |Math.random $ js/Math.random
              - a 0.5
          :schema $ quote $ Fn (-> Number) (:features :js-ffi)
        'tab-entries $ %{} 'CodeEntry
          :code $ quote $ def tab-entries
            []
              TabEntry :key :axis :position $ [] -400 240 0
              TabEntry :key :cubes :position $ [] -400 200 0
              TabEntry :key :spin-city :position $ [] -400 160 0
              TabEntry :key :bg :position $ [] -400 120 0
              TabEntry :key :conch :position $ [] -400 80 0
              TabEntry :key :curve-ball :position $ [] -400 40 0
              TabEntry :key :spin-city :position $ [] -400 0 0
              TabEntry :key :fiber-bending :position $ [] -400 -40 0
              TabEntry :key :plate-bending :position $ [] -400 -80 0
              TabEntry :key :mushroom :position $ [] -400 -120 0
              TabEntry :key :branches :position $ [] -400 -160 0
              TabEntry :key :lamps :position $ [] -300 80 0
              TabEntry :key :line-wave :position $ [] -300 40 0
              TabEntry :key :fireworks :position $ [] -300 0 0
              TabEntry :key :multiple-branches :position $ [] -300 -40 0
              TabEntry :key :drag-point :position $ [] -300 -80 0
              TabEntry :key :stitch :position $ [] -300 -120 0
              TabEntry :key :sparklers :position $ [] -300 -160 0
              TabEntry :key :lotus :position $ [] -300 -200 0
              TabEntry :key :rose :position $ [] -200 0 0
              TabEntry :key :fountain :position $ [] -200 -40 0
              TabEntry :key :tube :position $ [] -200 -80 0
              TabEntry :key :strip-light :position $ [] -200 -120 0
              TabEntry :key :segments :position $ [] -200 -160 0
              TabEntry :key :segments-curves :position $ [] -200 -200 0
              TabEntry :key :bunch :position $ [] -200 -240 0
          :schema $ quote $ List TabEntry
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.app.container $ :require
          triadica.alias :refer $ group PackedValue
          triadica.comp.tabs :refer $ comp-tabs TabEntry TabsProps
          triadica.comp.drag-point :refer $ comp-drag-point comp-button drag-point-props button-props
          triadica.app.shapes :refer $ bg-object cubes-object conch-object tiny-cube-object curve-ball spin-city fiber-bending plate-bending mushroom-object line-wave
          triadica.comp.axis :refer $ comp-axis
          triadica.config :refer $ hide-tabs?
          triadica.app.comp.branches :refer $ comp-branches comp-multiple-branches
          triadica.app.comp.lamps :refer $ comp-lamps comp-lotus comp-rose
          triadica.app.comp.fireworks :refer $ comp-fireworks comp-sparklers comp-fountain comp-bunch-fireworks
          triadica.app.comp.line-wave :refer $ comp-line-wave
          triadica.comp.stitch :refer $ comp-stitch stitch-props
          triadica.comp.line :refer $ comp-tube comp-brush tube-props brush-props CurveInput
          triadica.comp.bunch :refer $ comp-strip-light strip-light-props StripEndpoints
          triadica.config :refer $ inline-shader
          triadica.comp.segments :refer $ comp-segments comp-segments-curves segments-props segments-curves-props SegmentLine SegmentTree
          triadica.math :refer $ rotate-3d-fn fibo-grid-range
          triadica.vector :refer $ v-scale v-normalize v+
          triadica.core :refer $ >> dynamic-map-field dynamic-tag-field dynamic-number-field dynamic-number-list-field
          triadica.global :refer $ SceneTree StateTree DispatchOp
    'triadica.app.main $ %{} 'FileEntry
      :defs $ {}
        '*store $ %{} 'CodeEntry
          :code $ quote $ defref *store
            let
                initial-tab $ match
                  .unwrap-or (get-env |tab) |bunch-fireworks
                  |axis :axis
                  |cubes :cubes
                  |spin-city :spin-city
                  |bg :bg
                  |conch :conch
                  |curve-ball :curve-ball
                  |fiber-bending :fiber-bending
                  |plate-bending :plate-bending
                  |mushroom :mushroom
                  |branches :branches
                  |multiple-branches :multiple-branches
                  |lamps :lamps
                  |line-wave :line-wave
                  |fireworks :fireworks
                  |fountain :fountain
                  |lotus :lotus
                  |rose :rose
                  |drag-point :drag-point
                  |stitch :stitch
                  |sparklers :sparklers
                  |tube :tube
                  |strip-light :strip-light
                  |segments :segments
                  |segments-curves :segments-curves
                  _ :bunch-fireworks
              AppStore :v 0 :tab initial-tab :p1 ([] 0 0 0) :states $ empty-state-tree
          :schema $ quote $ Ref AppStore
        'canvas $ %{} 'CodeEntry
          :code $ quote $ def canvas
            .unwrap-or-else (query-selector |canvas)
              fn () $ raise "|canvas element not found"
          :schema $ quote DomElementHost
        'dispatch! $ %{} 'CodeEntry
          :code $ quote $ defn dispatch! (op data)
            when dev? $ js/console.log |Dispatch: op data
            match op
              (:state cursor)
                let
                    store @*store
                  reset! *store $ assoc store :states $ update-states (:states store) cursor data
                  render-app!
              (:action tag)
                if (= tag :city-spin)
                  do
                    swap! *dirty-uniforms update :spin-city $ fn (x)
                      + x $ * 0.01 $ .unwrap-or (any:downcast data Number) 0
                    paint-canvas!
                  let
                      store @*store
                      next $ match tag
                        :cube-right $ Some $ assoc store :v
                          inc $ :v store
                        :tab-focus $ match (any:downcast data Tag)
                          (:some next-tab)
                            Some $ assoc store :tab next-tab
                          (:none) None
                        :move-p1 $ match
                          any:downcast data $ List Number
                          (:some next-p1)
                            Some $ assoc store :p1 next-p1
                          (:none) None
                        _ $ do (js/console.warn "|unknown op" tag) None
                    match next
                      (:some next-store)
                        do (reset! *store next-store) (render-app!)
                      (:none) &unit
            , &unit
          :schema $ quote $ Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
        'main! $ %{} 'CodeEntry
          :code $ quote $ defn main! ()
            if dev? $ calcit.js/load-console-formatter!
            twgl/setDefaults $ calcit.js/&js-object :attribPrefix |a_
            inject-hud!
            reset-canvas-size! canvas
            let
                context $ .?!getContext canvas |webgl $ calcit.js/&js-object :antialias true
              when (js-present? context)
                reset! *gl-context $ Some context
            render-app!
            render-control!
            start-control-loop! 10 on-control-event
            calcit.js/set! js/window.onresize $ fn (event) (reset-canvas-size! canvas) (paint-canvas!)
            ; render-loop!
            setup-mouse-events! canvas
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'reload! $ %{} 'CodeEntry
          :code $ quote $ defn reload! ()
            if (js-nullish? build-errors)
              do (render-app!) (replace-control-loop! 10 on-control-event) (setup-mouse-events! canvas)
                calcit.js/set! js/window.onresize $ fn (event) (reset-canvas-size! canvas) (paint-canvas!)
                let
                    hud-ok $ js-cast hud! $ Fn String String (-> Unit) (:features :io :js-ffi)
                  hud-ok |ok~ |OK
              let
                  hud-err $ js-cast hud! $ Fn String (JsNullish JsObject) (-> Unit) (:features :io :js-ffi)
                hud-err |error build-errors
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'render-app! $ %{} 'CodeEntry
          :code $ quote $ defn render-app! ()
            load-objects! (comp-container @*store)
              fn (op data) (dispatch! op data)
            paint-canvas!
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'render-loop! $ %{} 'CodeEntry
          :code $ quote $ defn render-loop! ()
            js/requestAnimationFrame $ fn (a) (paint-canvas!) (render-loop!)
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.app.main $ :require (|./calcit.build-errors :default build-errors) (|bottom-tip :default hud!)
          triadica.config :refer $ dev? dpr
          |twgl.js :as twgl
          touch-control.core :refer $ render-control! start-control-loop! replace-control-loop!
          triadica.core :refer $ handle-key-event on-control-event load-objects! paint-canvas! handle-screen-click! setup-mouse-events! reset-canvas-size! update-states
          triadica.global :refer $ *gl-context DispatchOp empty-state-tree
          triadica.hud :refer $ inject-hud!
          triadica.app.container :refer $ comp-container AppStore
          triadica.app.shapes :refer $ *dirty-uniforms
          js-ffi.browser :refer $ DomElementHost query-selector
    'triadica.app.shapes $ %{} 'FileEntry
      :defs $ {}
        '*dirty-uniforms $ %{} 'CodeEntry
          :code $ quote $ defref *dirty-uniforms
            {} $ :spin-city 0
          :schema $ quote $ Ref (Map Tag Number)
        '*prev-mouse-x $ %{} 'CodeEntry
          :code $ quote $ defref *prev-mouse-x 0
          :schema $ quote $ Ref Number
        'SpinCityVertex $ %{} 'CodeEntry
          :code $ quote $ defstruct SpinCityVertex (:radius Number) (:depth Number) (:angle Number) (:index Number)
          :schema $ quote StructDef
        'bg-object $ %{} 'CodeEntry
          :code $ quote $ defn bg-object ()
            let
                size 50
                geo $ ->
                  range $ + 1 size
                  mapcat $ fn (i)
                    fn-type $ Fn Number $ ->
                      List $ List Number
                    map
                      range $ + 1 size
                      fn (j)
                        -> ([] i 0 j)
                          map $ fn (p) (* p 600)
                          update 1 $ fn (y) (- y 1000)
                          update 2 $ fn (z) (- z 1000)
                indices $ -> (range size)
                  mapcat $ fn (i)
                    fn-type $ Fn Number $ ->
                      List $ List Number
                    map (range size)
                      fn (j) ([] i j)
                  mapcat $ fn (point)
                    fn-type $ Fn (List Number)
                      -> $ List Number
                    let[] (i j) point $ let
                        from $ + j $ * (+ 1 size) i
                      concat
                        [] from (+ from 1)
                          + from $ + 2 size
                        [] from
                          + from $ + 2 size
                          + from $ + 1 size
              object $ ->
                object-spec :triangles (inline-shader |bg.vert) (inline-shader |bg.frag)
                assoc :points $ Some geo
                assoc :indices $ Some indices
          :schema $ quote $ Fn (-> SceneTree) (:features :js-ffi)
        'conch-object $ %{} 'CodeEntry
          :code $ quote $ defn conch-object ()
            let
                vs $ range 0 400
                dt 0.08
                dr 0.6
                dy 1.5
                dpy 0.8
                geo $ -> vs
                  mapcat $ fn (i)
                    fn-type $ Fn Number $ ->
                      List $ List Number
                    let
                        ri $ + 40 $ * dr i
                        rs $ * 0.4 $ - ri 20
                      []
                        []
                          * rs $ cos $ + 0.3 (* i dt)
                          * i dpy
                          * rs $ sin $ + 0.3 (* i dt)
                        []
                          * (pow ri 1.4) 0.2 $ cos $ * i dt
                          * i dy 1
                          * (pow ri 1.4) 0.2 $ sin $ * i dt
                  prepend $ [] 0 0 0
                indices $ -> vs $ mapcat
                  fn (i)
                    fn-type $ Fn Number $ -> (List Number)
                    let
                        v $ * i 2
                      [] v (+ v 1) (+ v 2)
                radius-bounds $ -> vs $ mapcat
                  fn (i)
                    fn-type $ Fn Number $ -> (List Number)
                    let
                        v $ + 40 $ * dr i
                      [] v v v
              object $ ->
                object-spec :triangles (inline-shader |tree.vert) (inline-shader |tree.frag)
                assoc :points $ Some $ map geo
                  fn (p)
                    assoc p 2 $ -
                      .unwrap-or (nth p 2) 0
                      , 200
                assoc :indices $ Some indices
                assoc :attributes $ Some $ {} (:radius_bound radius-bounds)
          :schema $ quote $ Fn (-> SceneTree) (:features :js-ffi)
        'cubes-object $ %{} 'CodeEntry
          :code $ quote $ defn cubes-object ()
            let
                geo $ [] ([] -0.5 -0.5 0) ([] -0.5 0.5 0) ([] 0.5 0.5 0) ([] 0.5 -0.5 0) ([] -0.5 -0.5 -1) ([] -0.5 0.5 -1) ([] 0.5 0.5 -1) ([] 0.5 -0.5 -1)
                indices $ [] 0 1 1 2 2 3 3 0 0 4 1 5 2 6 3 7 4 5 5 6 6 7 7 4
              object $ ->
                object-spec :lines (inline-shader |lines.vert) (inline-shader |lines.frag)
                assoc :points $ Some $ concat (map geo move-point) (map geo move-point-2) (map geo move-point-3) (map geo move-point-4)
                assoc :indices $ Some $ concat indices
                  map indices $ fn (x) (+ x 8)
                  map indices $ fn (x) (+ x 16)
                  map indices $ fn (x) (+ x 24)
          :schema $ quote $ Fn (-> SceneTree) (:features :js-ffi)
        'curve-ball $ %{} 'CodeEntry
          :code $ quote $ defn curve-ball ()
            let
                r 320
                size 3000
                geo $ -> (range size)
                  map $ fn (i)
                    let
                        t $ &/ (* 2 &PI i) size
                        t' $ &/
                          * 2 &PI $ inc i
                          , size
                        p $ []
                          * r $ cos t
                          * r $ sin t
                          , -100
                        p' $ []
                          * r $ cos t'
                          * r $ sin t'
                          , -100
                        p+d $ &v+ p $ [] 4 4 0
                        p'+d $ &v+ p' $ [] 4 4 0
                      []
                        assert-type
                          {} (:position p) (:radian i)
                          Map Tag PackedValue
                        assert-type
                          {} (:position p') (:radian i)
                          Map Tag PackedValue
                        assert-type
                          {} (:position p'+d) (:radian i)
                          Map Tag PackedValue
                        assert-type
                          {} (:position p) (:radian i)
                          Map Tag PackedValue
                        assert-type
                          {} (:position p+d) (:radian i)
                          Map Tag PackedValue
                        assert-type
                          {} (:position p'+d) (:radian i)
                          Map Tag PackedValue
              object $ ->
                object-spec :triangles (inline-shader |curve-ball.vert) (inline-shader |curve-ball.frag)
                assoc :packed-attrs $ Some geo
          :schema $ quote $ Fn (-> SceneTree) (:features :js-ffi)
        'fiber-bending $ %{} 'CodeEntry
          :code $ quote $ defn fiber-bending ()
            let
                size 300
                radius 200
                seg-size 300
                segments $ -> (range size)
                  map $ fn (i)
                    let
                        ri $ &/ i size
                        angle $ * &PI ri
                        rw $ &* radius $ sin angle
                        rh $ &* radius $ cos angle
                        ri+1 $ &/ (inc i) size
                        angle-next $ * &PI ri+1
                        rw-next $ &* radius $ sin angle-next
                        rh-next $ &* radius $ cos angle-next
                      -> (range seg-size)
                        map $ fn (j)
                          let
                              rj $ &/ j seg-size
                              rj+1 $ &/ (inc j) seg-size
                              rj-next $ &/ j seg-size
                              rj+1-next $ &/ (inc j) seg-size
                              p0 $ []
                                &* rw $ cos $ * rj 2 &PI
                                , rh $ &* rw
                                  sin $ * rj 2 &PI
                              p4 $ []
                                &* rw-next $ cos $ * rj+1-next 2 &PI
                                , rh-next $ &* rw-next
                                  sin $ * rj+1-next 2 &PI
                            []
                              {} $ :position p0
                              {} $ :position $ []
                                &* rw $ cos $ * rj+1 2 &PI
                                , rh
                                  &* rw $ sin $ * rj+1 2 &PI
                              {} $ :position p4
                              {} $ :position p0
                              {} $ :position $ []
                                &* rw-next $ cos $ * rj-next 2 &PI
                                , rh-next
                                  &* rw-next $ sin $ * rj-next 2 &PI
                              {} $ :position p4
              object $ ->
                object-spec :triangles (inline-shader |fiber-bending.vert) (inline-shader |fiber-bending.frag)
                assoc :packed-attrs $ Some segments
          :schema $ quote $ Fn (-> SceneTree) (:features :js-ffi)
        'move-point $ %{} 'CodeEntry
          :code $ quote $ defn move-point (p)
            let
                scaled $ map p $ fn (i) (* i 400)
              assoc
                assoc scaled 1 $ +
                  .unwrap-or (nth scaled 1) 0
                  , 0
                , 2 $ -
                  .unwrap-or (nth scaled 2) 0
                  , 1200
          :schema $ quote $ Fn (List Number)
            -> $ List Number
        'move-point-2 $ %{} 'CodeEntry
          :code $ quote $ defn move-point-2 (p)
            let
                scaled $ map p $ fn (i) (* i 400)
              assoc
                assoc
                  assoc scaled 0 $ +
                    .unwrap-or (nth scaled 0) 0
                    , 600
                  , 1 $ +
                    .unwrap-or (nth scaled 1) 0
                    , 0
                , 2 $ -
                  .unwrap-or (nth scaled 2) 0
                  , 1200
          :schema $ quote $ Fn (List Number)
            -> $ List Number
        'move-point-3 $ %{} 'CodeEntry
          :code $ quote $ defn move-point-3 (p)
            let
                scaled $ map p $ fn (i) (* i 200)
              assoc
                assoc scaled 1 $ +
                  .unwrap-or (nth scaled 1) 0
                  , 400
                , 2 $ -
                  .unwrap-or (nth scaled 2) 0
                  , 1200
          :schema $ quote $ Fn (List Number)
            -> $ List Number
        'move-point-4 $ %{} 'CodeEntry
          :code $ quote $ defn move-point-4 (p)
            let
                scaled $ map p $ fn (i) (* i 800)
              assoc
                assoc
                  assoc scaled 0 $ -
                    .unwrap-or (nth scaled 0) 0
                    , 800
                  , 1 $ -
                    .unwrap-or (nth scaled 1) 0
                    , 800
                , 2 $ -
                  .unwrap-or (nth scaled 2) 0
                  , 1600
          :schema $ quote $ Fn (List Number)
            -> $ List Number
        'mushroom-object $ %{} 'CodeEntry
          :code $ quote $ defn mushroom-object ()
            let
                size 200
                radius 400
                seg-size 1200
                segments $ -> (range size)
                  map $ fn (i)
                    let
                        ri $ &/ i size
                        rw $ &* radius ri
                        ri+1 $ &/ (inc i) size
                        rw-next $ &* radius ri+1
                      -> (range seg-size)
                        map $ fn (j)
                          let
                              rj $ &/ j seg-size
                              rj+1 $ &/ (inc j) seg-size
                              rj-next $ &/ j seg-size
                              rj+1-next $ &/ (inc j) seg-size
                              p0 $ []
                                &* rw $ cos $ * rj 2 &PI
                                , 0 $ &* rw
                                  sin $ * rj 2 &PI
                              p4 $ []
                                &* rw-next $ cos $ * rj+1-next 2 &PI
                                , 0 $ &* rw-next
                                  sin $ * rj+1-next 2 &PI
                            []
                              {} $ :position p0
                              {} $ :position $ []
                                &* rw $ cos $ * rj+1 2 &PI
                                , 0
                                  &* rw $ sin $ * rj+1 2 &PI
                              {} $ :position p4
                              {} $ :position p0
                              {} $ :position $ []
                                &* rw-next $ cos $ * rj-next 2 &PI
                                , 0
                                  &* rw-next $ sin $ * rj-next 2 &PI
                              {} $ :position p4
              object $ ->
                object-spec :triangles (inline-shader |mushroom.vert) (inline-shader |mushroom.frag)
                assoc :packed-attrs $ Some segments
          :schema $ quote $ Fn (-> SceneTree) (:features :js-ffi)
        'plate-bending $ %{} 'CodeEntry
          :code $ quote $ defn plate-bending ()
            let
                size 600
                radius 400
                seg-size 600
                segments $ -> (range size)
                  map $ fn (i)
                    let
                        ri $ &/ i size
                        rw $ &* radius ri
                        ri+1 $ &/ (inc i) size
                        rw-next $ &* radius ri+1
                      -> (range seg-size)
                        map $ fn (j)
                          let
                              rj $ &/ j seg-size
                              rj+1 $ &/ (inc j) seg-size
                              rj-next $ &/ j seg-size
                              rj+1-next $ &/ (inc j) seg-size
                              p0 $ []
                                &* rw $ cos $ * rj 2 &PI
                                , 0 $ &* rw
                                  sin $ * rj 2 &PI
                              p4 $ []
                                &* rw-next $ cos $ * rj+1-next 2 &PI
                                , 0 $ &* rw-next
                                  sin $ * rj+1-next 2 &PI
                            []
                              {} $ :position p0
                              {} $ :position $ []
                                &* rw $ cos $ * rj+1 2 &PI
                                , 0
                                  &* rw $ sin $ * rj+1 2 &PI
                              {} $ :position p4
                              {} $ :position p0
                              {} $ :position $ []
                                &* rw-next $ cos $ * rj-next 2 &PI
                                , 0
                                  &* rw-next $ sin $ * rj-next 2 &PI
                              {} $ :position p4
              object $ ->
                object-spec :triangles (inline-shader |plate-bending.vert) (inline-shader |plate-bending.frag)
                assoc :packed-attrs $ Some segments
          :schema $ quote $ Fn (-> SceneTree) (:features :js-ffi)
        'spin-city $ %{} 'CodeEntry
          :code $ quote $ defn spin-city ()
            let
                seed $ [] ([] 4 1) ([] 5 1) ([] 6 2) ([] 8 1) ([] 9 3) ([] 12 1) ([] 13 1) ([] 14 2) ([] 16 2)
                units 20
                data $ mapcat seed $ fn (pair)
                  fn-type $ Fn (List Number)
                    -> $ List SpinCityVertex
                  let
                      radius $ .unwrap-or (nth pair 0) 0
                      depth $ .unwrap-or (nth pair 1) 0
                    mapcat (range units)
                      fn (idx)
                        let
                            angle $ * 2 &PI $ / idx units
                          map (range 36)
                            fn (index)
                              SpinCityVertex :radius radius :depth depth :angle angle :index index
              object $ ->
                object-spec :triangles (inline-shader |spin-city.vert) (inline-shader |spin-city.frag)
                assoc :attributes $ Some $ {}
                  :radius $ map data $ fn (vertex) (:radius vertex)
                  :depth $ map data $ fn (vertex) (:depth vertex)
                  :angle $ map data $ fn (vertex) (:angle vertex)
                  :index $ map data $ fn (vertex) (:index vertex)
                assoc :get-uniforms $ Some $ fn ()
                  calcit.js/&js-object :citySpin $ .unwrap-or (get @*dirty-uniforms :spin-city) 0
          :schema $ quote $ Fn (-> SceneTree) (:features :js-ffi :state)
        'tiny-cube-object $ %{} 'CodeEntry
          :code $ quote $ defn tiny-cube-object (v)
            let
                geo $ [] ([] -0.5 -0.5 0) ([] -0.5 0.5 0) ([] 0.5 0.5 0) ([] 0.5 -0.5 0) ([] -0.5 -0.5 -1) ([] -0.5 0.5 -1) ([] 0.5 0.5 -1) ([] 0.5 -0.5 -1)
                indices $ [] 0 1 1 2 2 3 3 0 0 4 1 5 2 6 3 7 4 5 5 6 6 7 7 4
                position $ []
                  + 400 $ * v 10
                  , 400 -1200
              object $ ->
                object-spec :lines (inline-shader |lines.vert) (inline-shader |lines.frag)
                assoc :points $ Some $ map geo
                  fn (p)
                    -> p
                      map $ fn (i) (* i 40)
                      &v+ position
                assoc :indices $ Some indices
                assoc :hit-region $ Some $ -> (hit-region position 20)
                  assoc :on-hit $ Some $ fn (e d!)
                    d! (DispatchOp :action :cube-right) (any:box 0)
                    , &unit
                  assoc :on-mousedown $ Some $ fn (e d!) (println |mouse-down e)
                    reset! *prev-mouse-x $ e :client-x
                    , &unit
                  assoc :on-mousemove $ Some $ fn (e d!) (println |mouse-move e)
                    let
                        x $ e :client-x
                      d! (DispatchOp :action :city-spin)
                        any:box $ - x @*prev-mouse-x
                      reset! *prev-mouse-x x
                    , &unit
                  assoc :on-mouseup $ Some $ fn (e d!) (println |mouseup e) &unit
          :schema $ quote $ Fn Number (-> SceneTree) (:features :io :js-ffi :state)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.app.shapes $ :require (|twgl.js :as twgl)
          triadica.config :refer $ inline-shader
          triadica.alias :refer $ object object-spec PackedValue
          triadica.global :refer $ *dirty-uniforms SceneTree DispatchOp hit-region
          triadica.vector :refer $ &v+
          triadica.core :refer $ dynamic-number-field
    'triadica.comp.axis $ %{} 'FileEntry
      :defs $ {}
        'AxisProps $ %{} 'CodeEntry
          :code $ quote $ defstruct AxisProps (:radius Number) (:segments Number) (:length Number)
          :schema $ quote StructDef
        'comp-axis $ %{} 'CodeEntry
          :code $ quote $ defn comp-axis (o)
            let
                options $ .unwrap-or o $ AxisProps :radius 2 :segments 10 :length 400
                radius $ :radius options
                segments $ :segments options
                length $ :length options
                neg-length $ negate length
              comp-tube $ ->
                tube-props $ CurveInput :multi $ []
                  interpolate-line-positions ([] neg-length 0 0) ([] length 0 0) segments
                  interpolate-line-positions ([] 0 neg-length 0) ([] 0 length 0) segments
                  interpolate-line-positions ([] 0 0 neg-length) ([] 0 0 length) segments
                assoc :circle-step $ Some 6
                assoc :normal0 $ Some $ [] 1 1 1
                assoc :vertex-shader $ Some $ inline-shader |axis.vert
                assoc :fragment-shader $ Some $ inline-shader |axis.frag
                assoc :radius $ Some radius
          :schema $ quote $ Fn (Option AxisProps) (-> SceneTree) (:features :io :js-ffi)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.comp.axis $ :require
          triadica.alias :refer $ group object
          triadica.config :refer $ inline-shader
          triadica.math :refer $ &v+
          triadica.comp.line :refer $ comp-tube tube-props CurveInput interpolate-line-positions
          triadica.core :refer $ dynamic-number-field
          triadica.global :refer $ SceneTree
    'triadica.comp.bunch $ %{} 'FileEntry
      :defs $ {}
        'StripEndpoints $ %{} 'CodeEntry
          :doc "|The numeric endpoints of a single strip segment."
          :code $ quote $ defstruct StripEndpoints
            :from $ List Number
            :to $ List Number
          :schema $ quote StructDef
        'StripLightProps $ %{} 'CodeEntry
          :code $ quote $ defstruct StripLightProps (:lines StripSource)
            :color $ Option $ List Number
            :step $ Option Number
            :offset $ Option Number
            :dot-radius $ Option Number
            :gravity $ Option $ List Number
            :draw-mode $ Option Tag
            :vertex-shader $ Option String
            :fragment-shader $ Option String
          :schema $ quote StructDef
        'StripMesh $ %{} 'CodeEntry
          :code $ quote $ defunion StripMesh (Map Tag triadica.alias/PackedValue) (List StripMesh)
          :schema $ quote UnionDef
        'StripSource $ %{} 'CodeEntry
          :doc "|One strip segment or a nested group of segments."
          :code $ quote $ defunion StripSource triadica.comp.bunch/StripEndpoints (List StripSource)
          :schema $ quote UnionDef
        'assemble-strip-lines $ %{} 'CodeEntry
          :code $ quote $ defn assemble-strip-lines (xs hexagon-shape step gravity)
            match xs
              (triadica.comp.bunch/StripEndpoints segment)
                let
                    points $ build-strip-points (:from segment) (:to segment) step gravity
                  -> points $ map $ fn (position)
                    fn-type $ Fn (List Number) (-> StripMesh)
                    -> hexagon-shape $ map $ fn (idx)
                      fn-type $ Fn Number $ -> StripMesh
                      assert-type
                        {} (:position position) (:direction idx)
                        Map Tag triadica.alias/PackedValue
              (List segments)
                .map segments $ fn (segment)
                  fn-type $ Fn StripSource $ -> StripMesh
                  assemble-strip-lines segment hexagon-shape step gravity
          :schema $ quote $ Fn StripSource (List Number) Number (List Number)
            -> $ List StripMesh
            :features :io
        'build-strip-points $ %{} 'CodeEntry
          :code $ quote $ defn build-strip-points (p q step gravity)
            let
                v $ &v- q p
                l $ v-length v
                dd $ &/ l step
                size $ floor dd
                left $ &* 0.5 $ - l (&* size step)
                unit $ v-normalize v
                dist $ ->
                  range $ inc size
                  map $ fn (idx)
                    + left $ * idx step
                l-middle $ * 0.25 l l
              -> dist $ map $ fn (ratio)
                let
                    s $ abs $ &- ratio (&* 0.5 l)
                  &v+
                    &v+ p $ v-scale unit ratio
                    v-scale gravity $ &- l-middle $ pow s 2
          :schema $ quote $ Fn (List Number) (List Number) Number (List Number)
            -> $ List $ List Number
            :features :io :js-ffi
        'comp-strip-light $ %{} 'CodeEntry
          :code $ quote $ defn comp-strip-light (options)
            let
                lines $ :lines options
                color $ .unwrap-or (:color options) ([] 0.2 0.9 0.6)
                step $ .unwrap-or (:step options) 4
                offset $ .unwrap-or (:offset options) 4
                dot-radius $ .unwrap-or (:dot-radius options) 2
                gravity $ .unwrap-or (:gravity options) ([] 0 -0.0001 0)
                hexagon-shape $ [] 0 1 2 0 2 3 0 3 4 0 4 5
              object $ ->
                object-spec
                  .unwrap-or (:draw-mode options) :triangles
                  .unwrap-or (:vertex-shader options) (inline-shader |strip-light.vert)
                  .unwrap-or (:fragment-shader options) (inline-shader |strip-light.frag)
                assoc :packed-attrs $ Some $ assemble-strip-lines lines hexagon-shape step gravity
                assoc :get-uniforms $ Some $ fn ()
                  calcit.js/&js-object :u_color (calcit.js/to-js-data color) :u_offset offset :u_dot_radius dot-radius
          :schema $ quote $ Fn StripLightProps (-> SceneTree) (:features :io :js-ffi)
        'strip-light-props $ %{} 'CodeEntry
          :code $ quote $ defn strip-light-props (lines)
            StripLightProps :lines lines :color None :step None :offset None :dot-radius None :gravity None :draw-mode None :vertex-shader None :fragment-shader None
          :schema $ quote $ Fn StripSource (-> StripLightProps)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.comp.bunch $ :require
          triadica.config :refer $ inline-shader
          triadica.alias :refer $ group object object-spec
          triadica.math :refer $ square
          triadica.vector :refer $ &v+ v-cross v-scale v-dot &v- v-normalize v-length
          triadica.global :refer $ SceneTree
    'triadica.comp.drag-point $ %{} 'FileEntry
      :defs $ {}
        '*drag-cache $ %{} 'CodeEntry
          :code $ quote $ defref *drag-cache
            {} (:x 0) (:y 0)
          :schema $ quote $ Ref (Map Tag Number)
        'ButtonProps $ %{} 'CodeEntry
          :code $ quote $ defstruct ButtonProps
            :position $ List Number
            :size Number
            :color $ List Number
            :vertex-shader $ Option String
            :fragment-shader $ Option String
          :schema $ quote StructDef
        'DragPointProps $ %{} 'CodeEntry
          :code $ quote $ defstruct DragPointProps
            :position $ List Number
            :ignore-moving? Bool
            :size Number
            :color $ List Number
            :vertex-shader $ Option String
            :fragment-shader $ Option String
          :schema $ quote StructDef
        'SliderProps $ %{} 'CodeEntry
          :code $ quote $ defstruct SliderProps
            :position $ List Number
            :size Number
            :color $ List Number
            :vertex-shader $ Option String
            :fragment-shader $ Option String
          :schema $ quote StructDef
        'button-props $ %{} 'CodeEntry
          :code $ quote $ defn button-props (position)
            ButtonProps :position position :size 20 :color ([] 0.6 1 0.56) :vertex-shader None :fragment-shader None
          :schema $ quote $ Fn (List Number) (-> ButtonProps)
        'comp-button $ %{} 'CodeEntry
          :code $ quote $ defn comp-button (props on-click)
            let
                position $ :position props
                size $ :size props
                color $ :color props
                geo $ [] ([] 1 0 0) ([] -1 0 0) ([] 0 1 0) ([] 0 -1 0) ([] 0 0 1) ([] 0 0 -1)
                indices $ [] 0 5 2 1 4 2 1 5 3 0 4 3
              object $ ->
                object-spec :triangles
                  .unwrap-or (:vertex-shader props) (inline-shader |drag-point.vert)
                  .unwrap-or (:fragment-shader props) (inline-shader |drag-point.frag)
                assoc :hit-region $ Some $ assoc (hit-region position size) :on-hit
                  Some $ fn (e d!)
                    fn-type $ Fn js-ffi.browser/MouseEventHost
                      Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
                      -> Unit
                      :features :io :js-ffi :state
                    on-click e d!
                assoc :packed-attrs $ Some $ -> indices
                  map $ fn (i)
                    fn-type $ Fn Number $ -> (Map Tag PackedValue)
                    {}
                      :position $ ->
                        .unwrap-or (nth geo i) ([] 0 0 0)
                        map $ fn (x) (* x size)
                        &v+ position
                      :color color
          :schema $ quote $ Fn ButtonProps
            Fn js-ffi.browser/MouseEventHost
              Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            -> SceneTree
            :features :js-ffi
        'comp-drag-point $ %{} 'CodeEntry
          :code $ quote $ defn comp-drag-point (props on-move)
            let
                position $ :position props
                ignore-moving? $ :ignore-moving? props
                geo $ [] ([] 1 0 0) ([] -1 0 0) ([] 0 1 0) ([] 0 -1 0) ([] 0 0 1) ([] 0 0 -1)
                size $ :size props
                color $ :color props
                indices $ [] 0 5 2 1 4 2 1 5 3 0 4 3
                handle-drag! $ fn (x y d!)
                  fn-type $ Fn Number Number
                    Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
                    -> Unit
                    :features :io :js-ffi :state
                  let
                      prev @*drag-cache
                      dx $ - x $ .unwrap-or (get prev :x) 0
                      dy $ -
                        .unwrap-or (get prev :y) 0
                        , y
                      look-distance $ new-lookat-point
                      upward @*viewer-upward
                      rightward $ v-scale (v-cross upward @*viewer-forward) -1
                      s $ noted "|size factor of light cone in negative direction" back-cone-scale
                      r $ &/
                        v-dot (&v- position @*viewer-position) look-distance
                        +
                          square $ .unwrap-or (nth look-distance 0) 0
                          square $ .unwrap-or (nth look-distance 1) 0
                          square $ .unwrap-or (nth look-distance 2) 0
                      scale-radio $ noted "|webgl canvas maps to [-1,1], need scaling" $ * 0.002 0.5 (drag-number js/window.innerWidth 0)
                      screen_scale $ &/ (&+ r s) (&+ s 1)
                    on-move
                      &v+ position $ v-scale
                        &v+ (v-scale rightward dx) (v-scale upward dy)
                        &/ screen_scale scale-radio
                      , d!
                on-down $ fn (e d!)
                  fn-type $ Fn js-ffi.browser/MouseEventHost
                    Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
                    -> Unit
                    :features :io :js-ffi :state
                  let
                      x $ e :client-x
                      y $ e :client-y
                    reset! *drag-cache $ {} (:x x) (:y y)
                  , &unit
                on-move-ev $ fn (e d!)
                  fn-type $ Fn js-ffi.browser/MouseEventHost
                    Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
                    -> Unit
                    :features :io :js-ffi :state
                  let
                      x $ e :client-x
                      y $ e :client-y
                    handle-drag! x y d!
                    reset! *drag-cache $ {} (:x x) (:y y)
                  , &unit
                on-up $ fn (e d!)
                  fn-type $ Fn js-ffi.browser/MouseEventHost
                    Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
                    -> Unit
                    :features :io :js-ffi :state
                  let
                      x $ e :client-x
                      y $ e :client-y
                    handle-drag! x y d!
                  , &unit
              object $ ->
                object-spec :triangles
                  .unwrap-or (:vertex-shader props) (inline-shader |drag-point.vert)
                  .unwrap-or (:fragment-shader props) (inline-shader |drag-point.frag)
                assoc :hit-region $ Some $ -> (hit-region position size)
                  assoc :on-mousedown $ Some on-down
                  assoc :on-mouseup $ Some on-up
                  assoc :on-mousemove $ if ignore-moving? None $ Some on-move-ev
                assoc :packed-attrs $ Some $ -> indices
                  map $ fn (i)
                    fn-type $ Fn Number $ -> (Map Tag PackedValue)
                    {}
                      :position $ ->
                        .unwrap-or (nth geo i) ([] 0 0 0)
                        map $ fn (x) (* x size)
                        &v+ position
                      :color color
          :schema $ quote $ Fn DragPointProps
            Fn (List Number)
              Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            -> SceneTree
            :features :js-ffi :state
        'comp-slider $ %{} 'CodeEntry
          :code $ quote $ defn comp-slider (props on-move)
            let
                position $ :position props
                geo $ [] ([] 1 0 0) ([] -1 0 0) ([] 0 1 0) ([] 0 -1 0) ([] 0 0 1) ([] 0 0 -1)
                size $ :size props
                color $ :color props
                indices $ [] 0 5 2 1 4 2 1 5 3 0 4 3
                handle-drag! $ fn (x y d!)
                  fn-type $ Fn Number Number
                    Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
                    -> Unit
                    :features :io :js-ffi :state
                  let
                      prev @*drag-cache
                      dx $ - x $ .unwrap-or (get prev :x) 0
                      dy $ -
                        .unwrap-or (get prev :y) 0
                        , y
                    on-move ([] dx dy) d!
                on-down $ fn (e d!)
                  fn-type $ Fn js-ffi.browser/MouseEventHost
                    Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
                    -> Unit
                    :features :io :js-ffi :state
                  let
                      x $ e :client-x
                      y $ e :client-y
                    reset! *drag-cache $ {} (:x x) (:y y)
                  , &unit
                on-move-ev $ fn (e d!)
                  fn-type $ Fn js-ffi.browser/MouseEventHost
                    Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
                    -> Unit
                    :features :io :js-ffi :state
                  let
                      x $ e :client-x
                      y $ e :client-y
                    handle-drag! x y d!
                    reset! *drag-cache $ {} (:x x) (:y y)
                  , &unit
                on-up $ fn (e d!)
                  fn-type $ Fn js-ffi.browser/MouseEventHost
                    Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
                    -> Unit
                    :features :io :js-ffi :state
                  let
                      x $ e :client-x
                      y $ e :client-y
                    handle-drag! x y d!
                  , &unit
              object $ ->
                object-spec :triangles
                  .unwrap-or (:vertex-shader props) (inline-shader |drag-point.vert)
                  .unwrap-or (:fragment-shader props) (inline-shader |drag-point.frag)
                assoc :hit-region $ Some $ -> (hit-region position 20)
                  assoc :on-mousedown $ Some on-down
                  assoc :on-mousemove $ Some on-move-ev
                  assoc :on-mouseup $ Some on-up
                assoc :packed-attrs $ Some $ -> indices
                  map $ fn (i)
                    fn-type $ Fn Number $ -> (Map Tag PackedValue)
                    {}
                      :position $ ->
                        .unwrap-or (nth geo i) ([] 0 0 0)
                        map $ fn (x) (* x size)
                        &v+ position
                      :color color
          :schema $ quote $ Fn SliderProps
            Fn (List Number)
              Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            -> SceneTree
            :features :js-ffi :state
        'drag-number $ %{} 'CodeEntry
          :code $ quote $ defn drag-number (value fallback)
            if (js-present? value) (js-ffi.contract/expect-number |pointer.coordinate value) fallback
          :schema $ quote $ Fn (JsNullish JsObject) Number (-> Number) (:features :js-ffi)
        'drag-point-props $ %{} 'CodeEntry
          :code $ quote $ defn drag-point-props (position)
            DragPointProps :position position :ignore-moving? false :size 20 :color ([] 0.6 1 0.56) :vertex-shader None :fragment-shader None
          :schema $ quote $ Fn (List Number) (-> DragPointProps)
        'slider-props $ %{} 'CodeEntry
          :code $ quote $ defn slider-props (position)
            SliderProps :position position :size 20 :color ([] 0.6 1 0.56) :vertex-shader None :fragment-shader None
          :schema $ quote $ Fn (List Number) (-> SliderProps)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.comp.drag-point $ :require
          triadica.config :refer $ inline-shader back-cone-scale
          triadica.alias :refer $ group object object-spec PackedValue
          triadica.math :refer $ square
          triadica.perspective :refer $ *viewer-upward *viewer-forward new-lookat-point *viewer-position
          triadica.vector :refer $ &v+ v-cross v-scale v-dot &v-
          triadica.core :refer $ dynamic-number-list-field dynamic-number-field dynamic-bool-field
          triadica.global :refer $ SceneTree DispatchOp hit-region
    'triadica.comp.line $ %{} 'FileEntry
      :defs $ {}
        'BrushProps $ %{} 'CodeEntry
          :code $ quote $ defstruct BrushProps (:curve CurveInput)
            :brush $ Option $ List Number
            :brush1 $ Option $ List Number
            :brush2 $ Option $ List Number
            :draw-mode $ Option Tag
            :vertex-shader $ Option String
            :fragment-shader $ Option String
            :get-uniforms $ Option $ Fn (-> JsObject) (:features :js-ffi)
          :schema $ quote StructDef
        'CurveInput $ %{} 'CodeEntry
          :code $ quote $ defenum CurveInput
            :single $ List $ Map Tag PackedValue
            :multi $ List $ List (Map Tag PackedValue)
          :schema $ quote EnumDef
        'TubeProps $ %{} 'CodeEntry
          :code $ quote $ defstruct TubeProps (:curve CurveInput)
            :radius $ Option Number
            :normal0 $ Option $ List Number
            :circle-step $ Option Number
            :draw-mode $ Option Tag
            :vertex-shader $ Option String
            :fragment-shader $ Option String
            :get-uniforms $ Option $ Fn (-> JsObject) (:features :js-ffi)
          :schema $ quote StructDef
        'brush-props $ %{} 'CodeEntry
          :code $ quote $ defn brush-props (curve)
            BrushProps :curve curve :brush None :brush1 None :brush2 None :draw-mode None :vertex-shader None :fragment-shader None :get-uniforms None
          :schema $ quote $ Fn CurveInput (-> BrushProps)
        'build-brush-points $ %{} 'CodeEntry
          :code $ quote $ defn build-brush-points (points brush brush1 brush2)
            ->
              range $ dec $ .len points
              map $ fn (idx)
                let
                    p-raw $ .unwrap-or (nth points idx) ({})
                    q-raw $ .unwrap-or
                      nth points $ inc idx
                      {}
                  []
                    [] (assoc p-raw :brush zero-2d) (assoc p-raw :brush brush) (assoc q-raw :brush zero-2d) (assoc p-raw :brush brush) (assoc q-raw :brush zero-2d) (assoc q-raw :brush brush)
                    match brush1
                      (:some b)
                        [] (assoc p-raw :brush zero-2d) (assoc p-raw :brush b) (assoc q-raw :brush zero-2d) (assoc p-raw :brush b) (assoc q-raw :brush zero-2d) (assoc q-raw :brush b)
                      (:none) ([])
                    match brush2
                      (:some b)
                        [] (assoc p-raw :brush zero-2d) (assoc p-raw :brush b) (assoc q-raw :brush zero-2d) (assoc p-raw :brush b) (assoc q-raw :brush zero-2d) (assoc q-raw :brush b)
                      (:none) ([])
          :schema $ quote $ Fn
            List $ Map Tag PackedValue
            List Number
            Option $ List Number
            Option $ List Number
            -> $ List $ List
              List $ Map Tag PackedValue
        'build-tube-points $ %{} 'CodeEntry
          :code $ quote $ defn build-tube-points (points radius normal0 circle-step)
            let
                d-angle $ / (* 2 &PI) circle-step
              ->
                range $ dec $ .len points
                map $ fn (idx)
                  let
                      p-raw $ .unwrap-or (nth points idx) ({})
                      q-raw $ .unwrap-or
                        nth points $ inc idx
                        {}
                      at-end? $ < (&+ idx 2) (.len points)
                      p $ match (get p-raw :position)
                        (:some val)
                          match val
                            (List xs) xs
                            (Number _n) ([] 0 0 0)
                        (:none) ([] 0 0 0)
                      q $ match (get q-raw :position)
                        (:some val)
                          match val
                            (List xs) xs
                            (Number _n) ([] 0 0 0)
                        (:none) ([] 0 0 0)
                      q2 $ if at-end?
                        match
                          get
                            .unwrap-or
                              nth points $ &+ idx 2
                              {}
                            , :position
                          (:some val)
                            match val
                              (List xs) xs
                              (Number _n) p
                          (:none) p
                        , p
                      v $ &v- q p
                      v2 $ if at-end? (&v- q2 q) (&v- q p)
                      direction1 $ v-normalize $ v-cross v normal0
                      direction2 $ v-normalize $ v-cross direction1 v
                      direction3 $ v-normalize $ v-cross v2 normal0
                      direction4 $ v-normalize $ v-cross direction3 v2
                    -> (range circle-step)
                      map $ fn (c-idx)
                        let
                            p0 $ &v+
                              &v+ p $ v-scale direction1 $ * radius
                                cos $ * c-idx d-angle
                              v-scale direction2 $ * radius $ sin (* c-idx d-angle)
                            p1 $ &v+
                              &v+ p $ v-scale direction1 $ * radius
                                cos $ * (inc c-idx) d-angle
                              v-scale direction2 $ * radius $ sin
                                * (inc c-idx) d-angle
                            p2 $ &v+
                              &v+ q $ v-scale direction3 $ * radius
                                cos $ * c-idx d-angle
                              v-scale direction4 $ * radius $ sin (* c-idx d-angle)
                            p3 $ &v+
                              &v+ q $ v-scale direction3 $ * radius
                                cos $ * (inc c-idx) d-angle
                              v-scale direction4 $ * radius $ sin
                                * (inc c-idx) d-angle
                            output $ [] (assoc p-raw :position p0) (assoc p-raw :position p1) (assoc q-raw :position p2) (assoc p-raw :position p1) (assoc q-raw :position p2) (assoc q-raw :position p3)
                          , output
          :schema $ quote $ Fn
            List $ Map Tag PackedValue
            , Number (List Number) Number
              -> $ List $ List
                List $ Map Tag PackedValue
              :features :io
          :tests $ [] $ %{} 'TestEntry (:name |tube-keeps-positions-and-metadata)
            :code $ quote $ let
                points $ []
                  assert-type
                    {}
                      :position $ [] 0 0 0
                      :label 1
                    Map Tag PackedValue
                  assert-type
                    {}
                      :position $ [] 10 0 0
                      :label 2
                    Map Tag PackedValue
                  assert-type
                    {}
                      :position $ [] 20 0 0
                      :label 3
                    Map Tag PackedValue
                packed $ build-tube-points points 1 ([] 0 0 1) 4
                first-vertex $ .unwrap $ nth
                  .unwrap $ nth
                    .unwrap $ nth packed 0
                    , 0
                  , 0
              assert= 2 $ .len packed
              match
                .unwrap $ get first-vertex :position
                (List pos)
                  assert= ([] 0 -1 0) pos
                (Number _n) (assert= true false)
              match
                .unwrap $ get first-vertex :label
                (Number label) (assert= 1 label)
                (List _xs) (assert= true false)
        'comp-brush $ %{} 'CodeEntry
          :code $ quote $ defn comp-brush (options)
            let
                brush $ .unwrap-or (:brush options) ([] 8 0)
                brush1 $ :brush1 options
                brush2 $ :brush2 options
                packed $ match (:curve options)
                  (:multi curves)
                    assert-type
                      map curves $ fn (child) (build-brush-points child brush brush1 brush2)
                      , triadica.alias/PackedTree
                  (:single points)
                    assert-type (build-brush-points points brush brush1 brush2) triadica.alias/PackedTree
              object $ ->
                object-spec
                  .unwrap-or (:draw-mode options) :triangles
                  .unwrap-or (:vertex-shader options) (inline-shader |brush.vert)
                  .unwrap-or (:fragment-shader options) (inline-shader |brush.frag)
                assoc :packed-attrs $ Some packed
                assoc :get-uniforms $ :get-uniforms options
          :schema $ quote $ Fn BrushProps (-> SceneTree) (:features :js-ffi)
        'comp-tube $ %{} 'CodeEntry
          :code $ quote $ defn comp-tube (options)
            let
                radius $ .unwrap-or (:radius options) 10
                normal0 $ .unwrap-or (:normal0 options) ([] 0 0 1)
                circle-step $ .unwrap-or (:circle-step options) 8
                packed $ match (:curve options)
                  (:multi curves)
                    assert-type
                      map curves $ fn (child) (build-tube-points child radius normal0 circle-step)
                      , triadica.alias/PackedTree
                  (:single points)
                    assert-type (build-tube-points points radius normal0 circle-step) triadica.alias/PackedTree
              object $ ->
                object-spec
                  .unwrap-or (:draw-mode options) :triangles
                  .unwrap-or (:vertex-shader options) (inline-shader |lines.vert)
                  .unwrap-or (:fragment-shader options) (inline-shader |lines.frag)
                assoc :packed-attrs $ Some packed
                assoc :get-uniforms $ :get-uniforms options
          :schema $ quote $ Fn TubeProps (-> SceneTree) (:features :io :js-ffi)
        'interpolate-line-positions $ %{} 'CodeEntry
          :code $ quote $ defn interpolate-line-positions (a b n)
            let
                ratio $ / 1 n
              ->
                range $ inc n
                map $ fn (idx)
                  {} $ :position $ &v+
                    v-scale a $ * ratio idx
                    v-scale b $ * ratio $ - n idx
          :schema $ quote $ Fn (List Number) (List Number) Number
            -> $ List $ Map Tag PackedValue
        'read-optional-brush $ %{} 'CodeEntry
          :doc "|Decode optional packed brush attributes. A missing or nil value disables that brush."
          :code $ quote $ defn read-optional-brush (value)
            match value
              (:some raw)
                if (nil? raw) None $ match (decode-map-as raw triadica.alias/PackedValue)
                  (Number n)
                    Some $ [] n 0
                  (List components)
                    match (.len components)
                      1 $ Some $ .append components 0
                      2 $ Some components
                      _ $ raise "|Optional brush expects one or two components"
              (:none) None
          :schema $ quote $ Fn (Option Value)
            -> $ Option $ List Number
            :generics Value
            :open :decode
          :tests $ []
            %{} 'TestEntry (:name |normalizes-optional-brush-width)
              :code $ quote $ do
                assert= None $ read-optional-brush None
                assert=
                  Some $ [] 0 0
                  read-optional-brush $ Some 0
                assert=
                  Some $ [] 4 0
                  read-optional-brush $ Some $ [] 4
                assert=
                  Some $ [] 4 2
                  read-optional-brush $ Some $ [] 4 2
            %{} 'TestEntry (:expect-trap true) (:name |rejects-too-many-brush-components)
              :code $ quote $ read-optional-brush
                Some $ [] 4 2 1
            %{} 'TestEntry (:expect-trap true) (:name |rejects-non-numeric-brush-component)
              :code $ quote $ read-optional-brush
                Some $ [] 4 |bad
        'tube-props $ %{} 'CodeEntry
          :code $ quote $ defn tube-props (curve)
            TubeProps :curve curve :radius None :normal0 None :circle-step None :draw-mode None :vertex-shader None :fragment-shader None :get-uniforms None
          :schema $ quote $ Fn CurveInput (-> TubeProps)
        'zero-2d $ %{} 'CodeEntry
          :code $ quote $ def zero-2d ([] 0 0)
          :schema $ quote $ List Number
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.comp.line $ :require
          triadica.config :refer $ inline-shader
          triadica.alias :refer $ group object object-spec PackedValue
          triadica.math :refer $ square
          triadica.vector :refer $ &v+ v-cross v-scale v-dot &v- v-normalize v-length
          triadica.global :refer $ SceneTree
    'triadica.comp.segments $ %{} 'FileEntry
      :defs $ {}
        'SegmentLine $ %{} 'CodeEntry
          :code $ quote $ defstruct SegmentLine
            :from $ List Number
            :to $ List Number
            :color-index $ Option Number
            :width $ Option Number
          :schema $ quote StructDef
        'SegmentTree $ %{} 'CodeEntry
          :code $ quote $ defenum SegmentTree (:leaf SegmentLine)
            :branch $ List SegmentTree
          :schema $ quote EnumDef
        'SegmentsCurvesProps $ %{} 'CodeEntry
          :code $ quote $ defstruct SegmentsCurvesProps
            :curves $ List $ List (Map Tag PackedValue)
            :draw-mode $ Option Tag
            :vertex-shader $ Option String
            :fragment-shader $ Option String
            :get-uniforms $ Option $ Fn (-> JsObject) (:features :js-ffi)
          :schema $ quote StructDef
        'SegmentsProps $ %{} 'CodeEntry
          :code $ quote $ defstruct SegmentsProps (:segments SegmentTree)
            :width $ Option Number
            :draw-mode $ Option Tag
            :vertex-shader $ Option String
            :fragment-shader $ Option String
            :get-uniforms $ Option $ Fn (-> JsObject) (:features :js-ffi)
          :schema $ quote StructDef
        'build-curve-points $ %{} 'CodeEntry
          :code $ quote $ defn build-curve-points (points curve-ratio)
            let
                size $ .len points
              ->
                range $ dec size
                map $ fn (idx)
                  let
                      idx+1 $ inc idx
                      p-raw $ .unwrap-or (nth points idx) ({})
                      q-raw $ .unwrap-or (nth points idx+1) ({})
                      p $ match (get p-raw :position)
                        (:some v)
                          match v
                            (List xs) xs
                            (Number _n) ([] 0 0 0)
                        (:none) ([] 0 0 0)
                      q $ match (get q-raw :position)
                        (:some v)
                          match v
                            (List xs) xs
                            (Number _n) ([] 0 0 0)
                        (:none) ([] 0 0 0)
                      q2 $ if
                        < (inc idx+1) size
                        match
                          get
                            .unwrap-or
                              nth points $ inc idx+1
                              {}
                            , :position
                          (:some v)
                            match v
                              (List xs) xs
                              (Number _n) q
                          (:none) q
                        , q
                      direction $ &v- q p
                      direction2 $ &v- q2 q
                      p-width $ match (get p-raw :width)
                        (:some v)
                          match v
                            (Number n) n
                            (List _xs) 1
                        (:none) 1
                      q-width $ match (get q-raw :width)
                        (:some v)
                          match v
                            (Number n) n
                            (List _xs) 1
                        (:none) 1
                    assert-type
                      []
                        {} (:position p) (:brush 0) (:direction direction) (:curve_ratio curve-ratio) (:color_index idx) (:width p-width)
                        {} (:position q) (:brush 0) (:direction direction2) (:curve_ratio curve-ratio) (:color_index idx+1) (:width q-width)
                        {} (:position p) (:brush 1) (:direction direction) (:curve_ratio curve-ratio) (:color_index idx) (:width p-width)
                        {} (:position q) (:brush 0) (:direction direction2) (:curve_ratio curve-ratio) (:color_index idx+1) (:width q-width)
                        {} (:position q) (:brush 1) (:direction direction2) (:curve_ratio curve-ratio) (:color_index idx+1) (:width q-width)
                        {} (:position p) (:brush 1) (:direction direction) (:curve_ratio curve-ratio) (:color_index idx) (:width p-width)
                      List $ Map Tag PackedValue
          :schema $ quote $ Fn
            List $ Map Tag PackedValue
            , Number
              -> $ List $ List (Map Tag PackedValue)
        'comp-segments $ %{} 'CodeEntry
          :code $ quote $ defn comp-segments (options)
            let
                segments $ :segments options
                w0 $ .unwrap-or (:width options) 2
              object $ ->
                object-spec
                  .unwrap-or (:draw-mode options) :triangles
                  .unwrap-or (:vertex-shader options) (inline-shader |segments.vert)
                  .unwrap-or (:fragment-shader options) (inline-shader |segments.frag)
                assoc :packed-attrs $ Some $ traverse-lines segments
                  fn (segment)
                    fn-type $ Fn SegmentLine $ -> triadica.comp.bunch/StripMesh
                    let
                        from $ :from segment
                        to $ :to segment
                        direction $ &v- to from
                        color-idx $ .unwrap-or (:color-index segment) 0
                        width $ .unwrap-or (:width segment) w0
                      []
                        {} (:position from) (:brush 0) (:ratio 0) (:direction direction) (:width width) (:color_index color-idx)
                        {} (:position from) (:brush 1) (:ratio 0) (:direction direction) (:width width) (:color_index color-idx)
                        {} (:position to) (:brush 0) (:ratio 1) (:direction direction) (:width width) (:color_index color-idx)
                        {} (:position to) (:brush 0) (:ratio 1) (:direction direction) (:width width) (:color_index color-idx)
                        {} (:position from) (:brush 1) (:ratio 0) (:direction direction) (:width width) (:color_index color-idx)
                        {} (:position to) (:brush 1) (:ratio 1) (:direction direction) (:width width) (:color_index color-idx)
                assoc :get-uniforms $ :get-uniforms options
          :schema $ quote $ Fn SegmentsProps (-> SceneTree) (:features :js-ffi)
        'comp-segments-curves $ %{} 'CodeEntry
          :code $ quote $ defn comp-segments-curves (options)
            let
                curves $ :curves options
              object $ ->
                object-spec
                  .unwrap-or (:draw-mode options) :triangles
                  .unwrap-or (:vertex-shader options) (inline-shader |segments-curves.vert)
                  .unwrap-or (:fragment-shader options) (inline-shader |segments-curves.frag)
                assoc :packed-attrs $ Some $ let
                    size $ .len curves
                  map-indexed curves $ fn (idx c)
                    build-curve-points c $ &/ idx size
                assoc :get-uniforms $ :get-uniforms options
          :schema $ quote $ Fn SegmentsCurvesProps (-> SceneTree) (:features :js-ffi)
        'segments-curves-props $ %{} 'CodeEntry
          :code $ quote $ defn segments-curves-props (curves)
            SegmentsCurvesProps :curves curves :draw-mode None :vertex-shader None :fragment-shader None :get-uniforms None
          :schema $ quote $ Fn
            List $ List $ Map Tag PackedValue
            -> SegmentsCurvesProps
        'segments-props $ %{} 'CodeEntry
          :code $ quote $ defn segments-props (segments)
            SegmentsProps :segments segments :width None :draw-mode None :vertex-shader None :fragment-shader None :get-uniforms None
          :schema $ quote $ Fn SegmentTree (-> SegmentsProps)
        'traverse-lines $ %{} 'CodeEntry
          :code $ quote $ defn traverse-lines (xs f)
            match xs
              (:leaf seg) (f seg)
              (:branch children)
                map children $ fn (child) (traverse-lines child f)
          :schema $ quote $ Fn SegmentTree
            Fn SegmentLine $ -> triadica.comp.bunch/StripMesh
            -> triadica.comp.bunch/StripMesh
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.comp.segments $ :require
          triadica.config :refer $ inline-shader
          triadica.alias :refer $ group object object-spec PackedValue
          triadica.math :refer $ square
          triadica.vector :refer $ &v+ v-cross v-scale v-dot &v- v-normalize v-length
          triadica.core :refer $ dynamic-number-list-field dynamic-number-field
          triadica.global :refer $ SceneTree
    'triadica.comp.stitch $ %{} 'FileEntry
      :defs $ {}
        'StitchProps $ %{} 'CodeEntry
          :code $ quote $ defstruct StitchProps
            :chars $ List Number
            :position $ List Number
            :hit-region $ Option HitRegion
          :schema $ quote StructDef
        'comp-stitch $ %{} 'CodeEntry
          :code $ quote $ defn comp-stitch (props)
            let
                chars $ :chars props
                position $ :position props
                size 24
                gap 4
                s0 $ * 0.1 size
              group ({})
                object $ ->
                  object-spec :triangles (inline-shader |stitch-bg.vert) (inline-shader |stitch-bg.frag)
                  assoc :packed-attrs $ Some $ map-indexed chars
                    fn (idx c)
                      fn-type $ Fn Number Number $ ->
                        List $ Map Tag PackedValue
                      ->
                        [] ([] 0 0 0) ([] 1 0 0) ([] 1 -1 0) ([] 0 0 0) ([] 1 -1 0) ([] 0 -1 0)
                        map $ fn (x)
                          {} (:base position)
                            :position $ &v+ (v-scale x size)
                              v-scale
                                [] (+ size gap) 0 0
                                , idx
                  assoc :hit-region $ :hit-region props
                object $ ->
                  object-spec :triangles (inline-shader |stitch-line.vert) (inline-shader |stitch-line.frag)
                  assoc :packed-attrs $ Some $ map-indexed chars
                    fn (idx c)
                      let
                          pattern $ assert-type
                            &str:pad-left
                              &str:slice (&number:display-by c 2) 2 $ .len $ &number:display-by c 2
                              , 32 |0
                            , String
                        -> stitch-strokes $ map $ fn (info)
                          let
                              x $ match (get info :position)
                                (:some val)
                                  match val
                                    (List xs) xs
                                    (Number _n) ([] 0 0 0)
                                (:none) ([] 0 0 0)
                              data-idx $ match (get info :data)
                                (:some val)
                                  match val
                                    (Number n) n
                                    (List _xs) 0
                                (:none) 0
                            assert-type
                              {} (:base position)
                                :position $ &v+ (v-scale x s0)
                                  v-scale
                                    [] (+ size gap) 0 0
                                    , idx
                                :value $ if
                                  = |1 $ &str:slice pattern data-idx $ inc data-idx
                                  , 1 0
                              Map Tag PackedValue
          :schema $ quote $ Fn StitchProps (-> SceneTree) (:features :js-ffi)
        'stitch-props $ %{} 'CodeEntry
          :code $ quote $ defn stitch-props (chars)
            StitchProps :chars chars :position ([] 0 0 0) :hit-region None
          :schema $ quote $ Fn (List Number) (-> StitchProps)
        'stitch-strokes $ %{} 'CodeEntry
          :code $ quote $ def stitch-strokes
            let
                shift 0.2
              -> (range 4)
                mapcat $ fn (i)
                  fn-type $ Fn Number $ ->
                    List $ Map Tag PackedValue
                  -> (range 4)
                    mapcat $ fn (j)
                      fn-type $ Fn Number $ ->
                        List $ Map Tag PackedValue
                      let
                          base $ []
                            + 1 $ * j 2
                            - (* i -2) 1
                            , shift
                          base-bottom-right $ &v+ base $ [] 2 -2 0
                          base-top-right $ &v+ base $ [] 2 0 0
                          base-bottom-left $ &v+ base $ [] 0 -2 0
                          base-idx $ * 2 $ + (* i 4) j
                          base-idx-next $ inc base-idx
                        []
                          {}
                            :position $ &v+ base $ [] -0.2 0.2 0
                            :data base-idx
                          {}
                            :position $ &v+ base $ [] 0.2 0.2 0
                            :data base-idx
                          {}
                            :position $ &v+ base $ [] -0.2 -0.2 0
                            :data base-idx
                          {}
                            :position $ &v+ base $ [] 0.2 0.2 0
                            :data base-idx
                          {}
                            :position $ &v+ base $ [] -0.2 -0.2 0
                            :data base-idx
                          {}
                            :position $ &v+ base-bottom-right $ [] 0.2 0.2 0
                            :data base-idx
                          {}
                            :position $ &v+ base $ [] -0.2 -0.2 0
                            :data base-idx
                          {}
                            :position $ &v+ base-bottom-right $ [] 0.2 0.2 0
                            :data base-idx
                          {}
                            :position $ &v+ base-bottom-right $ [] -0.2 -0.2 0
                            :data base-idx
                          {}
                            :position $ &v+ base-bottom-right $ [] 0.2 0.2 0
                            :data base-idx
                          {}
                            :position $ &v+ base-bottom-right $ [] -0.2 -0.2 0
                            :data base-idx
                          {}
                            :position $ &v+ base-bottom-right $ [] 0.2 -0.2 0
                            :data base-idx
                          ; "|next stroke"
                          {}
                            :position $ &v+ base-top-right $ [] -0.2 0.2 0
                            :data base-idx-next
                          {}
                            :position $ &v+ base-top-right $ [] 0.2 -0.2 0
                            :data base-idx-next
                          {}
                            :position $ &v+ base-top-right $ [] 0.2 0.2 0
                            :data base-idx-next
                          {}
                            :position $ &v+ base-top-right $ [] -0.2 0.2 0
                            :data base-idx-next
                          {}
                            :position $ &v+ base-top-right $ [] 0.2 -0.2 0
                            :data base-idx-next
                          {}
                            :position $ &v+ base-bottom-left $ [] -0.2 0.2 0
                            :data base-idx-next
                          {}
                            :position $ &v+ base-top-right $ [] 0.2 -0.2 0
                            :data base-idx-next
                          {}
                            :position $ &v+ base-bottom-left $ [] 0.2 -0.2 0
                            :data base-idx-next
                          {}
                            :position $ &v+ base-bottom-left $ [] -0.2 0.2 0
                            :data base-idx-next
                          {}
                            :position $ &v+ base-bottom-left $ [] 0.2 -0.2 0
                            :data base-idx-next
                          {}
                            :position $ &v+ base-bottom-left $ [] -0.2 0.2 0
                            :data base-idx-next
                          {}
                            :position $ &v+ base-bottom-left $ [] -0.2 -0.2 0
                            :data base-idx-next
          :schema $ quote $ List (Map Tag PackedValue)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.comp.stitch $ :require
          triadica.config :refer $ inline-shader
          triadica.alias :refer $ group object object-spec PackedValue
          triadica.math :refer $ square
          triadica.vector :refer $ &v+ v-cross v-scale v-dot &v-
          triadica.core :refer $ dynamic-number-list-field dynamic-number-field
          triadica.global :refer $ SceneTree HitRegion
    'triadica.comp.tabs $ %{} 'FileEntry
      :defs $ {}
        'TabEntry $ %{} 'CodeEntry
          :code $ quote $ defstruct TabEntry (:key Tag)
            :position $ List Number
          :schema $ quote StructDef
        'TabsProps $ %{} 'CodeEntry
          :code $ quote $ defstruct TabsProps
            :position $ List Number
            :selected $ Option Tag
          :schema $ quote StructDef
        'comp-tabs $ %{} 'CodeEntry
          :code $ quote $ defn comp-tabs (entries props on-click)
            let
                base-position $ :position props
                selected $ :selected props
              group ({}) & $ -> entries $ map-indexed
                fn (idx entry)
                  fn-type $ Fn Number TabEntry (-> SceneTree) (:features :js-ffi)
                  let
                      key $ :key entry
                      position $ &v+ base-position $ :position entry
                      geo dice-shape-points
                      indices $ [] 0 5 2 1 4 2 1 5 3 0 4 3
                      on-hit-fn $ fn (e d!)
                        fn-type $ Fn js-ffi.browser/MouseEventHost
                          Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
                          -> Unit
                          :features :io :js-ffi :state
                        on-click key d!
                    group ({})
                      object $ ->
                        object-spec :triangles (inline-shader |tab.vert) (inline-shader |tab.frag)
                        assoc :points $ Some $ map geo
                          fn (p)
                            -> p
                              map $ fn (i) (* i 20)
                              &v+ position
                        assoc :indices $ Some indices
                        assoc :hit-region $ Some $ assoc (hit-region position 20) :on-hit (Some on-hit-fn)
                        assoc :attributes $ Some $ {}
                          :color_index $ repeat
                            if
                              match selected
                                (:some selected-key) (= selected-key key)
                                (:none) false
                              , 1 0
                            .len indices
                      let
                          v $ + 11 $ * 13607 idx
                          stitch-pos $ &v+ position $ [] 30 10 0
                        comp-stitch $ StitchProps :chars ([] v) :position stitch-pos :hit-region $ Some
                          assoc (hit-region stitch-pos 20) :on-hit $ Some on-hit-fn
          :schema $ quote $ Fn (List TabEntry) TabsProps
            Fn Tag
              Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            -> SceneTree
            :features :js-ffi
        'dice-shape-points $ %{} 'CodeEntry
          :code $ quote $ def dice-shape-points
            [] ([] 1 0 0) ([] -1 0 0) ([] 0 1 0) ([] 0 -1 0) ([] 0 0 1) ([] 0 0 -1)
          :schema $ quote $ List (List Number)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.comp.tabs $ :require
          triadica.config :refer $ inline-shader
          triadica.alias :refer $ group object object-spec
          triadica.comp.stitch :refer $ comp-stitch StitchProps
          triadica.vector :refer $ &v+
          triadica.core :refer $ dynamic-number-list-field
          triadica.global :refer $ SceneTree DispatchOp hit-region
    'triadica.config $ %{} 'FileEntry
      :defs $ {}
        '*shader-programs $ %{} 'CodeEntry
          :code $ quote $ defref *shader-programs ({})
          :schema $ quote $ Ref (Map String JsObject)
        'back-cone-scale $ %{} 'CodeEntry
          :code $ quote $ def back-cone-scale 0.1
          :schema $ quote Number
        'cached-build-program $ %{} 'CodeEntry
          :code $ quote $ defn cached-build-program (gl vs fs)
            let
                caches @*shader-programs
                field $ str vs &newline |@@@@@@ &newline fs
              match (get caches field)
                (:some cached) cached
                (:none)
                  let
                      hud-fn $ js-cast hud! $ Fn String String (-> Unit)
                      program $ js-ffi.contract/expect-object |twgl.createProgramInfo $ twgl/createProgramInfo gl
                        calcit.js/js-array (replace-vertex-shader vs) (replace-fragment-shader fs)
                        calcit.js/&js-object :errorCallback $ fn (msg)
                          fn-type $ Fn (JsNullish String) (-> Unit) (:features :io :js-ffi)
                          if (js-present? msg) (hud-fn |error msg)
                          , &unit
                    swap! *shader-programs assoc field program
                    , program
          :schema $ quote $ Fn JsObject String String (-> JsObject) (:features :js-ffi :state)
        'detect-mobile? $ %{} 'CodeEntry
          :code $ quote $ defn detect-mobile? ()
            <
              :width $ viewport
              , 768
          :schema $ quote $ Fn (-> Bool) (:features :js-ffi)
        'dev? $ %{} 'CodeEntry
          :code $ quote $ def dev?
            = |dev $ .unwrap-or (get-env |mode) |release
          :schema $ quote Bool
        'dpr $ %{} 'CodeEntry
          :code $ quote $ def dpr
            :device-pixel-ratio $ viewport
          :schema $ quote Number
        'glsl-colors-code $ %{} 'CodeEntry
          :code $ quote $ def glsl-colors-code (inline-shader |triadica-colors.glsl)
          :schema $ quote String
        'glsl-hsluv-code $ %{} 'CodeEntry
          :code $ quote $ def glsl-hsluv-code (inline-shader |triadica-hsluv.glsl)
          :schema $ quote String
        'glsl-noises-code $ %{} 'CodeEntry
          :code $ quote $ def glsl-noises-code (inline-shader |triadica-noises.glsl)
          :schema $ quote String
        'glsl-perspective-code $ %{} 'CodeEntry
          :code $ quote $ def glsl-perspective-code (inline-shader |triadica-perspective.glsl)
          :schema $ quote String
        'glsl-rotation-code $ %{} 'CodeEntry
          :code $ quote $ def glsl-rotation-code (inline-shader |triadica-rotation.glsl)
          :schema $ quote String
        'half-pi $ %{} 'CodeEntry
          :code $ quote $ def half-pi (* 0.5 &PI)
          :schema $ quote Number
        'hide-tabs? $ %{} 'CodeEntry
          :code $ quote $ def hide-tabs?
            = |true $ .unwrap-or (get-env |hide-tabs) |false
          :schema $ quote Bool
        'inline-shader $ %{} 'CodeEntry
          :code $ quote $ defmacro inline-shader (name)
            let
                shader $ if (blank? calcit-dirname) (str |shaders/ name)
                  let
                      dir $ if (ends-with? calcit-dirname |/) calcit-dirname $ str calcit-dirname |/
                    str dir |shaders/ name
              quasiquote $ include-text ~shader
          :schema $ quote $ Macro Syntax
            -> $ Expr String
        'mobile? $ %{} 'CodeEntry
          :code $ quote $ def mobile? (detect-mobile?)
          :schema $ quote Bool
        'post-effect? $ %{} 'CodeEntry
          :code $ quote $ def post-effect?
            = |on $ .unwrap-or (get-env |effect) |on
          :schema $ quote Bool
        'replace-fragment-shader $ %{} 'CodeEntry
          :code $ quote $ defn replace-fragment-shader (fs)
            let
                colors-replaced $ .replace (js-string fs) |{{triadica_colors}} glsl-colors-code
                noises-replaced $ .replace (js-string colors-replaced) |{{triadica_noises}} glsl-noises-code
              .replace (js-string noises-replaced) |{{triadica_hsluv}} glsl-hsluv-code
          :schema $ quote $ Fn String (-> String) (:features :js-ffi)
        'replace-vertex-shader $ %{} 'CodeEntry
          :code $ quote $ defn replace-vertex-shader (vs)
            let
                perspective-replaced $ .replace (js-string vs) |{{triadica_perspective}} glsl-perspective-code
                noises-replaced $ .replace (js-string perspective-replaced) |{{triadica_noises}} glsl-noises-code
              .replace (js-string noises-replaced) |{{triadica_rotation}} glsl-rotation-code
          :schema $ quote $ Fn String (-> String) (:features :js-ffi)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.config $ :require (|mobile-detect :default mobile-detect) (|twgl.js :as twgl)
          triadica.$meta :refer $ calcit-dirname
          |bottom-tip :default hud!
          js-ffi.browser :refer $ viewport
    'triadica.core $ %{} 'FileEntry
      :defs $ {}
        '*draw-fb $ %{} 'CodeEntry
          :code $ quote $ defref *draw-fb None
          :schema $ quote $ Ref (Option FramebufferCache)
        '*effect-x-fb $ %{} 'CodeEntry
          :code $ quote $ defref *effect-x-fb None
          :schema $ quote $ Ref (Option FramebufferCache)
        '*effect-y-fb $ %{} 'CodeEntry
          :code $ quote $ defref *effect-y-fb None
          :schema $ quote $ Ref (Option FramebufferCache)
        '*paint-pending? $ %{} 'CodeEntry
          :code $ quote $ defref *paint-pending? false
          :schema $ quote $ Ref Bool
        '>> $ %{} 'CodeEntry
          :code $ quote $ defn >> (states k)
            let
                parent-cursor $ :cursor states
                branch $ match
                  get (:children states) k
                  (:some existing) existing
                  (:none) (empty-state-tree)
              assoc branch :cursor $ conj parent-cursor k
          :schema $ quote $ Fn StateTree Tag (-> StateTree)
        'AttachmentsHost $ %{} 'CodeEntry
          :code $ quote $ deftrait AttachmentsHost (:first 'JsObject)
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} $ :first |0
          :schema $ quote Trait
          :tags $ #{} :ffi :js-host
        'FramebufferCache $ %{} 'CodeEntry
          :code $ quote $ defstruct FramebufferCache (:width Number) (:height Number) (:framebuffer JsObject)
          :schema $ quote StructDef
        'FramebufferInfoHost $ %{} 'CodeEntry
          :code $ quote $ deftrait FramebufferInfoHost (:attachments 'JsObject)
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} $ :attachments |attachments
          :schema $ quote Trait
          :tags $ #{} :ffi :js-host
        'HitTarget $ %{} 'CodeEntry
          :code $ quote $ defstruct HitTarget (:distance Number)
            :handler $ Fn MouseEventHost
              Fn DispatchOp Any (-> Unit) (:features :state :io :js-ffi)
              -> Unit
              :features :state :io :js-ffi
            :coord $ Option $ List Number
          :schema $ quote StructDef
        'JsReflectHost $ %{} 'CodeEntry
          :code $ quote $ deftrait JsReflectHost
            .set-key! $ Fn JsReflectHost JsObject String JsObject $ -> Bool
            .set-index! $ Fn JsReflectHost JsObject Number Number $ -> Bool
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} (:set-index! |set) (:set-key! |set)
          :schema $ quote Trait
        'NumericArrayNode $ %{} 'CodeEntry
          :code $ quote $ defunion NumericArrayNode Number (List NumericArrayNode)
          :schema $ quote UnionDef
        'ProgramInfoHost $ %{} 'CodeEntry
          :code $ quote $ deftrait ProgramInfoHost (:program 'JsObject)
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} $ :program |program
          :schema $ quote Trait
          :tags $ #{} :ffi :js-host
        'TwglPrimitivesHost $ %{} 'CodeEntry
          :code $ quote $ deftrait TwglPrimitivesHost
            .create-augmented-typed-array $ Fn TwglPrimitivesHost Number Number $ -> JsObject
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} $ :create-augmented-typed-array |createAugmentedTypedArray
          :schema $ quote Trait
        'WebGLClearHost $ %{} 'CodeEntry
          :code $ quote $ deftrait WebGLClearHost (:color-buffer-bit 'Number) (:depth-buffer-bit 'Number)
            .clear-color! $ Fn WebGLClearHost Number Number Number Number $ -> Unit
            .clear! $ Fn WebGLClearHost Number $ -> Unit
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} (:clear! |clear) (:clear-color! |clearColor) (:color-buffer-bit |COLOR_BUFFER_BIT) (:depth-buffer-bit |DEPTH_BUFFER_BIT)
          :schema $ quote Trait
        'WebGLDrawHost $ %{} 'CodeEntry
          :code $ quote $ deftrait WebGLDrawHost (:canvas 'JsObject) (:triangles 'Number) (:depth-test 'Number)
            .use-program! $ Fn WebGLDrawHost JsObject $ -> Unit
            .disable! $ Fn WebGLDrawHost Number $ -> Unit
            .viewport! $ Fn WebGLDrawHost Number Number Number Number $ -> Unit
            .enable! $ Fn WebGLDrawHost Number $ -> Unit
            .depth-func! $ Fn WebGLDrawHost Number $ -> Unit
            .depth-mask! $ Fn WebGLDrawHost Bool $ -> Unit
            .blend-func! $ Fn WebGLDrawHost Number Number $ -> Unit
          :ffi $ {} (:backend :js) (:kind :external-object) (:target :browser)
            :names $ {} (:blend-func! |blendFunc) (:canvas |canvas) (:depth-func! |depthFunc) (:depth-mask! |depthMask) (:depth-test |DEPTH_TEST) (:disable! |disable) (:enable! |enable) (:triangles |TRIANGLES) (:use-program! |useProgram) (:viewport! |viewport)
          :schema $ quote Trait
          :tags $ #{} :ffi :js-host
        'blur-at-direction $ %{} 'CodeEntry
          :code $ quote $ defn blur-at-direction (gl from-fb to-fb direction program buffer)
            let
                gl-host $ js-cast gl 'triadica.core/WebGLDrawHost
                canvas $ host-object-field |gl.canvas gl |canvas
                program-object $ host-object-field |program.program program |program
                texture $ framebuffer-first-texture from-fb
                triangles $ host-number-field |gl.TRIANGLES gl |TRIANGLES
              twgl/resizeFramebufferInfo gl to-fb
              twgl/resizeCanvasToDisplaySize canvas dpr
              twgl/bindFramebufferInfo gl to-fb
              gl-host .use-program! program-object
              twgl/setBuffersAndAttributes gl program buffer
              twgl/setUniforms program $ calcit.js/&js-object :tex1 texture :direction direction
              twgl/drawBufferInfo gl buffer triangles
              , &unit
          :schema $ quote $ Fn JsObject JsObject JsObject Number JsObject JsObject (-> Unit) (:features :js-ffi)
        'clear-gl! $ %{} 'CodeEntry
          :code $ quote $ defn clear-gl! (gl)
            let
                host $ js-cast gl 'triadica.core/WebGLClearHost
              host .clear-color! 0 0 0 1
              host .clear! $ bit-or (host :color-buffer-bit) (host :depth-buffer-bit)
              , &unit
          :schema $ quote $ Fn JsObject (-> Unit) (:features :js-ffi)
        'create-attribute-array $ %{} 'CodeEntry
          :code $ quote $ defn create-attribute-array (points)
            let
                p0 $ .unwrap-or (.first points) ([])
                pps $ mapcat points $ fn (p)
                  fn-type $ Fn (List Number)
                    -> $ List Number
                  , p
                num $ .len p0
                primitives $ js-cast twgl/primitives 'triadica.core/TwglPrimitivesHost
                reflect $ js-cast js/Reflect 'triadica.core/JsReflectHost
                position-array $ .create-augmented-typed-array primitives num $ .len points
              map-indexed pps $ fn (idx x)
                fn-type $ Fn Number Number (-> Bool) (:features :js-ffi)
                .set-index! reflect position-array idx x
              , position-array
          :schema $ quote $ Fn
            List $ List Number
            -> JsObject
            :features :js-ffi
        'create-scalar-attribute-array $ %{} 'CodeEntry
          :code $ quote $ defn create-scalar-attribute-array (points)
            let
                primitives $ js-cast twgl/primitives 'triadica.core/TwglPrimitivesHost
                reflect $ js-cast js/Reflect 'triadica.core/JsReflectHost
                position-array $ .create-augmented-typed-array primitives 1 $ .len points
              map-indexed points $ fn (idx x)
                fn-type $ Fn Number Number (-> Bool) (:features :js-ffi)
                .set-index! reflect position-array idx x
              , position-array
          :schema $ quote $ Fn (List Number) (-> JsObject) (:features :js-ffi)
        'dynamic-bool-field $ %{} 'CodeEntry
          :code $ quote $ defn dynamic-bool-field (source key fallback)
            match (get source key)
              (:some value)
                if (bool? value) value fallback
              (:none) fallback
          :schema $ quote $ Fn (Map Tag V) Tag Bool (-> Bool) (:generics V) (:open :decode)
        'dynamic-number-field $ %{} 'CodeEntry
          :code $ quote $ defn dynamic-number-field (source key fallback)
            match (get source key)
              (:some value)
                if (number? value) value fallback
              (:none) fallback
          :schema $ quote $ Fn (Map Tag V) Tag Number (-> Number) (:generics V) (:open :decode)
          :tests $ [] $ %{} 'TestEntry (:name |preserves-optional-field-values)
            :code $ quote $ do
              assert= 9 $ dynamic-number-field ({}) :v 9
              assert= 0 $ dynamic-number-field
                {} $ :v 0
                , :v 9
              assert= false $ dynamic-bool-field
                {} $ :v false
                , :v true
        'find-nearest $ %{} 'CodeEntry
          :code $ quote $ defn find-nearest (xs)
            match (first xs)
              (:none) None
              (:some candidate)
                let
                    remaining $ find-nearest $ rest xs
                  match remaining
                    (:none) (Some candidate)
                    (:some nearest)
                      if
                        < (:distance candidate) (:distance nearest)
                        Some candidate
                        , remaining
          :schema $ quote $ Fn (List HitTarget)
            -> $ Option HitTarget
        'flatten-objects $ %{} 'CodeEntry
          :code $ quote $ defn flatten-objects (tree)
            match tree
              (:group children) (mapcat children flatten-objects)
              (:object obj) ([] obj)
          :schema $ quote $ Fn SceneTree
            -> $ List SceneObject
          :tests $ [] $ %{} 'TestEntry (:name |preserves-node-kind-and-order)
            :code $ quote $ let
                first-obj $ SceneObject :draw-mode :lines :vertex-shader |v1 :fragment-shader |f1 :arrays None :get-uniforms None :hit-region None
                second-obj $ SceneObject :draw-mode :triangles :vertex-shader |v2 :fragment-shader |f2 :arrays None :get-uniforms None :hit-region None
                nested $ SceneTree :group $ [] (SceneTree :object second-obj)
                root $ SceneTree :group $ [] (SceneTree :object first-obj) nested
                flattened $ flatten-objects root
              assert= 2 $ .len flattened
              assert= :lines $ :draw-mode $ .unwrap (nth flattened 0)
              assert= :triangles $ :draw-mode $ .unwrap (nth flattened 1)
        'framebuffer-first-texture $ %{} 'CodeEntry
          :code $ quote $ defn framebuffer-first-texture (framebuffer)
            let
                attachments $ host-object-field |framebuffer.attachments framebuffer |attachments
              host-object-field |framebuffer.attachments.0 attachments |0
          :schema $ quote $ Fn JsObject (-> JsObject) (:features :js-ffi)
        'handle-screen-click! $ %{} 'CodeEntry
          :code $ quote $ defn handle-screen-click! (event)
            let
                x $ &- (event :client-x)
                  * 0.5 $ window-number js/window.innerWidth 0
                y $ negate $ &- (event :client-y)
                  * 0.5 $ window-number js/window.innerHeight 0
                scale-radio $ noted |webgl-canvas-maps-to-range $ * 0.002 0.5 (window-number js/window.innerWidth 0)
                touch-deviation $ noted |finger-not-very-accurate-on-pad-screen $ if mobile? 16 4
                *hit-targets-buffer $ assert-type
                  ref $ []
                  Ref $ List HitTarget
              traverse-tree @*objects-tree ([])
                fn (obj coord)
                  match (:hit-region obj)
                    (:none) &unit
                    (:some region)
                      match (:on-hit region)
                        (:none) &unit
                        (:some on-hit)
                          let
                              mapped-position $ transform-3d $ :position region
                              screen-position $ map mapped-position $ fn (p) (&* p scale-radio)
                              r $ .unwrap-or (nth mapped-position 2) 0
                              mapped-radius $ * scale-radio (:radius region)
                                &/ (inc back-cone-scale) (&+ r back-cone-scale)
                              distance $ c-distance screen-position $ [] x y
                            if
                              and
                                <= distance $ &max touch-deviation mapped-radius
                                noted |visible-at-front $ > r $ * -0.8 back-cone-scale
                              swap! *hit-targets-buffer conj $ HitTarget :distance r :handler on-hit :coord None
                              , &unit
                  , &unit
              match (find-nearest @*hit-targets-buffer)
                (:none) &unit
                (:some nearest)
                  do
                      :handler nearest
                      , event @*proxied-dispatch
                    , &unit
          :schema $ quote $ Fn MouseEventHost (-> Unit) (:features :io :js-ffi :state)
        'handle-screen-mousedown! $ %{} 'CodeEntry
          :code $ quote $ defn handle-screen-mousedown! (event)
            let
                x $ &- (event :client-x)
                  * 0.5 $ window-number js/window.innerWidth 0
                y $ negate $ &- (event :client-y)
                  * 0.5 $ window-number js/window.innerHeight 0
                scale-radio $ noted |webgl-canvas-maps-to-range $ * 0.002 0.5 (window-number js/window.innerWidth 0)
                touch-deviation $ noted |finger-not-very-accurate-on-pad-screen $ if mobile? 16 4
                *hit-targets-buffer $ assert-type
                  ref $ []
                  Ref $ List HitTarget
              traverse-tree @*objects-tree ([])
                fn (obj coord)
                  match (:hit-region obj)
                    (:none) &unit
                    (:some region)
                      match (:on-mousedown region)
                        (:none) &unit
                        (:some on-mousedown)
                          let
                              mapped-position $ transform-3d $ :position region
                              screen-position $ map mapped-position $ fn (p) (&* p scale-radio)
                              r $ .unwrap-or (nth mapped-position 2) 0
                              mapped-radius $ * scale-radio (:radius region)
                                &/ (inc back-cone-scale) (&+ r back-cone-scale)
                              distance $ c-distance screen-position $ [] x y
                            if
                              and
                                <= distance $ &max touch-deviation mapped-radius
                                noted |visible-at-front $ > r $ * -0.8 back-cone-scale
                              swap! *hit-targets-buffer conj $ HitTarget :distance r :handler on-mousedown :coord $ Some coord
                              , &unit
                  , &unit
              match (find-nearest @*hit-targets-buffer)
                (:none) &unit
                (:some nearest)
                  do
                    match (:coord nearest)
                      (:some coord) (swap! *mouse-holding-paths conj coord)
                      (:none) &unit
                    (:handler nearest) event @*proxied-dispatch
                    , &unit
          :schema $ quote $ Fn MouseEventHost (-> Unit) (:features :io :js-ffi :state)
        'handle-screen-mousemove! $ %{} 'CodeEntry
          :code $ quote $ defn handle-screen-mousemove! (event)
            let
                paths @*mouse-holding-paths
              if
                not $ empty? paths
                &doseq (p paths)
                  do
                    match (load-tree-node @*objects-tree p)
                      (:none) &unit
                      (:some node)
                        match node
                          (:group _children) &unit
                          (:object obj)
                            match (:hit-region obj)
                              (:none) &unit
                              (:some region)
                                match (:on-mousemove region)
                                  (:none) &unit
                                  (:some on-move) (on-move event @*proxied-dispatch)
                    , &unit
            , &unit
          :schema $ quote $ Fn MouseEventHost (-> Unit) (:features :io :js-ffi :state)
        'handle-screen-mouseup! $ %{} 'CodeEntry
          :code $ quote $ defn handle-screen-mouseup! (event)
            let
                paths @*mouse-holding-paths
              if-not (empty? paths)
                do
                  &doseq (p paths)
                    do
                      match (load-tree-node @*objects-tree p)
                        (:none) &unit
                        (:some node)
                          match node
                            (:group _children) &unit
                            (:object obj)
                              match (:hit-region obj)
                                (:none) &unit
                                (:some region)
                                  match (:on-mouseup region)
                                    (:none) &unit
                                    (:some on-up) (on-up event @*proxied-dispatch)
                      , &unit
                  reset! *mouse-holding-paths $ []
            , &unit
          :schema $ quote $ Fn MouseEventHost (-> Unit) (:features :io :js-ffi :state)
        'host-number-field $ %{} 'CodeEntry
          :code $ quote $ defn host-number-field (label object key)
            expect-number label $ object-field label object key
          :schema $ quote $ Fn String JsObject String (-> Number) (:features :js-ffi)
        'host-object-field $ %{} 'CodeEntry
          :code $ quote $ defn host-object-field (label object key)
            expect-object label $ object-field label object key
          :schema $ quote $ Fn String JsObject String (-> JsObject) (:features :js-ffi)
        'load-objects! $ %{} 'CodeEntry
          :code $ quote $ defn load-objects! (tree dispatch!)
            let
                gl $ .unwrap-or-else @*gl-context $ fn () (raise "|gl context not initialized")
              reset! *objects-tree tree
              reset! *objects-buffer $ []
              reset! *proxied-dispatch dispatch!
              traverse-tree tree ([])
                fn (obj coord)
                  let
                      vs $ :vertex-shader obj
                      fs $ :fragment-shader obj
                      program $ cached-build-program gl vs fs
                      buffer $ twgl/createBufferInfoFromArrays gl $ .unwrap-or (:arrays obj) (calcit.js/&js-object)
                    swap! *objects-buffer conj $ triadica.global/RenderBuffer :program (expect-object |object.program program) :buffer (expect-object |object.buffer buffer) :draw-mode (:draw-mode obj) :uniforms $ fn (uniforms)
                      fn-type $ Fn JsObject (-> JsObject) (:features :js-ffi)
                      object-uniforms obj uniforms
                  , &unit
          :schema $ quote $ Fn SceneTree
            Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
            -> Unit
            :features :io :js-ffi :state
        'load-sized-buffer! $ %{} 'CodeEntry
          :code $ quote $ defn load-sized-buffer! (gl *fb-ref w h)
            let
                cached-framebuffer $ match @*fb-ref
                  (:none) None
                  (:some cached)
                    if
                      and
                        &= w $ :width cached
                        &= h $ :height cached
                      Some $ :framebuffer cached
                      , None
              match cached-framebuffer
                (:some framebuffer) framebuffer
                (:none)
                  let
                      fresh $ js-ffi.contract/expect-object |twgl.createFramebufferInfo $ twgl/createFramebufferInfo gl
                    reset! *fb-ref $ Some $ FramebufferCache :width w :height h :framebuffer fresh
                    , fresh
          :schema $ quote $ Fn JsObject
            Ref $ Option FramebufferCache
            , Number Number (-> JsObject) (:features :js-ffi :state)
        'load-tree-node $ %{} 'CodeEntry
          :code $ quote $ defn load-tree-node (tree path)
            loop
                node tree
                remaining path
              fn-type $ Fn SceneTree (List Number)
                -> $ Option SceneTree
              match (.first remaining)
                (:none) (Some node)
                (:some idx)
                  match node
                    (:object _obj) None
                    (:group children)
                      match (nth children idx)
                        (:none) None
                        (:some child)
                          recur child $ rest remaining
          :schema $ quote $ Fn SceneTree (List Number)
            -> $ Option SceneTree
          :tests $ [] $ %{} 'TestEntry (:name |resolves-legacy-child-paths)
            :code $ quote $ let
                leaf-obj $ SceneObject :draw-mode :lines :vertex-shader |v :fragment-shader |f :arrays None :get-uniforms None :hit-region None
                leaf-node $ SceneTree :object leaf-obj
                group-node $ SceneTree :group $ [] leaf-node
                root $ SceneTree :group $ [] group-node
              assert= (Some root)
                load-tree-node root $ []
              assert= (Some leaf-node)
                load-tree-node root $ [] 0 0
              assert= None $ load-tree-node root $ [] -1
              assert= None $ load-tree-node root $ [] 0 1
        'mutably-write-array! $ %{} 'CodeEntry
          :code $ quote $ defn mutably-write-array! (data write-array!)
            match data
              (Number value) (write-array! value)
              (List children)
                &doseq (child children) (mutably-write-array! child write-array!)
            , &unit
          :schema $ quote $ Fn NumericArrayNode
            Fn Number $ -> Unit
            -> Unit
          :tests $ [] $ %{} 'TestEntry (:name |nested-write-order)
            :code $ quote $ let
                values $ ref $ assert-type ([]) (List Number)
                write! $ fn (value)
                  fn-type $ Fn Number $ -> Unit
                  swap! values append value
                  , &unit
                input $ decode-map-as
                  [] 1
                    [] 2 ([] 3) ([])
                    , 4
                  , NumericArrayNode
              mutably-write-array! input write!
              assert= ([] 1 2 3 4) @values
        'object-uniforms $ %{} 'CodeEntry
          :code $ quote $ defn object-uniforms (obj uniforms)
            let
                el-uniforms $ match (:get-uniforms obj)
                  (:some get-u) (get-u)
                  (:none) (calcit.js/&js-object)
              js-ffi.contract/expect-object |uniforms.assign $ js/Object.assign el-uniforms uniforms
          :schema $ quote $ Fn SceneObject JsObject (-> JsObject) (:features :js-ffi)
        'on-control-event $ %{} 'CodeEntry
          :code $ quote $ defn on-control-event (elapsed states delta)
            let
                l-move $ map (:left-move states) refine-strength
                r-move $ map (:right-move states) refine-strength
                r-delta $ :right-move delta
                l-delta $ :left-move delta
                left-a? $ :left-a? states
                right-a? $ or (:right-a? states) (:shift? states)
                right-b? $ :right-b? states
                left-b? $ :left-b? states
              ; println |L l-move |R r-move
              when
                not= 0 $ nth l-move 1
                move-viewer-by! 0 0 $ negate $ * 2 elapsed (nth l-move 1)
              when
                not= 0 $ nth l-move 0
                rotate-glance-by!
                  * -0.05 elapsed $ nth l-move 0
                  , 0
              when
                and (not right-a?)
                  not= ([] 0 0) r-move
                move-viewer-by!
                  * 2 elapsed $ nth r-move 0
                  * 2 elapsed $ nth r-move 1
                  , 0
              when
                and right-a? $ not= 0 $ nth r-move 1
                rotate-glance-by! 0 $ * 0.05 (nth r-move 1) elapsed
              when
                and right-a? $ not= 0 $ nth r-move 0
                spin-glance-by! $ * -0.05 (nth r-move 0) elapsed
              when
                or
                  not= l-move $ [] 0 0
                  not= r-move $ [] 0 0
                paint-canvas!
            , &unit
          :schema $ quote $ Fn Number ControlState ControlDelta (-> Unit) (:features :io :state)
        'paint-canvas! $ %{} 'CodeEntry
          :code $ quote $ defn paint-canvas! ()
            when (not @*paint-pending?) (reset! *paint-pending? true)
              js-ffi.browser/request-animation-frame! $ fn (timestamp)
                fn-type $ Fn Number (-> Unit) (:features :io :js-ffi :state)
                reset! *paint-pending? false
                let
                    gl $ .unwrap-or-else @*gl-context $ fn () (raise "|gl context not initialized")
                    gl-host $ js-cast gl 'triadica.core/WebGLDrawHost
                    scaled-width $ * dpr $ window-number js/window.innerWidth 0
                    scaled-height $ * dpr $ window-number js/window.innerHeight 0
                  ; js/console.log @*viewer-position @*viewer-forward @*viewer-upward
                  ; do (hud-display |position @*viewer-position) (hud-display |forward @*viewer-forward) (hud-display |upward @*viewer-upward)
                  let
                      look-at $ new-lookat-point
                      forward $ v-normalize look-at
                      rightward $ v-cross forward @*viewer-upward
                      uniforms $ calcit.js/&js-object :lookDistance (v-length look-at) :forward
                        calcit.js/to-js-data forward $ {} $ :js-array true
                        , :upward
                          calcit.js/to-js-data @*viewer-upward $ {} $ :js-array true
                          , :rightward
                            calcit.js/to-js-data rightward $ {} $ :js-array true
                            , :cameraPosition
                              calcit.js/to-js-data @*viewer-position $ {} $ :js-array true
                              , :coneBackScale back-cone-scale :viewportRatio $ &/ (window-number js/window.innerHeight 1) (window-number js/window.innerWidth 1)
                      draw-fb $ load-sized-buffer! gl *draw-fb scaled-width scaled-height
                      effect-x-fb $ load-sized-buffer! gl *effect-x-fb scaled-width scaled-height
                      effect-y-fb $ load-sized-buffer! gl *effect-y-fb scaled-width scaled-height
                    twgl/resizeCanvasToDisplaySize (host-object-field |gl.canvas gl |canvas) dpr
                    if post-effect?
                      do (twgl/resizeFramebufferInfo gl draw-fb) (twgl/bindFramebufferInfo gl draw-fb)
                      twgl/bindFramebufferInfo gl
                    gl-host .viewport! 0 0.0 scaled-width scaled-height
                    clear-gl! gl
                    gl-host .enable! $ host-number-field |gl.DEPTH_TEST gl |DEPTH_TEST
                    gl-host .depth-func! $ host-number-field |gl.LESS gl |LESS
                    ; .!depthFunc gl $ .-GREATER gl
                    gl-host .depth-mask! true
                    ; .!depthFunc gl $ .-ALWAYS gl
                    ; .!blendFunc gl (.-SRC_ALPHA gl) (.-ONE gl)
                    gl-host .enable! $ host-number-field |gl.BLEND gl |BLEND
                    gl-host .blend-func! (host-number-field |gl.SRC_ALPHA gl |SRC_ALPHA) (host-number-field |gl.ONE_MINUS_SRC_ALPHA gl |ONE_MINUS_SRC_ALPHA)
                    ; .!blendFunc gl (.-ONE gl) (.-ONE_MINUS_SRC_ALPHA gl)
                    ; .!enable gl $ .-CULL_FACE gl
                    ; .!cullFace gl $ .-BACK gl
                    ; .!cullFace gl $ .-FRONT_AND_BACK gl
                    &doseq (object @*objects-buffer)
                      let
                          program-info $ :program object
                          buffer-info $ :buffer object
                          read-uniforms $ :uniforms object
                          current-uniforms $ read-uniforms uniforms
                        gl-host .use-program! $ host-object-field |program.program program-info |program
                        twgl/setBuffersAndAttributes gl program-info buffer-info
                        twgl/setUniforms program-info current-uniforms
                        match (:draw-mode object)
                          :triangles $ twgl/drawBufferInfo gl buffer-info $ host-number-field |gl.TRIANGLES gl |TRIANGLES
                          :triangle-strip $ twgl/drawBufferInfo gl buffer-info $ host-number-field |gl.TRIANGLE_STRIP gl |TRIANGLE_STRIP
                          :triangle-fan $ twgl/drawBufferInfo gl buffer-info $ host-number-field |gl.TRIANGLE_FAN gl |TRIANGLE_FAN
                          :lines $ twgl/drawBufferInfo gl buffer-info $ host-number-field |gl.LINES gl |LINES
                          :line-strip $ twgl/drawBufferInfo gl buffer-info $ host-number-field |gl.LINE_STRIP gl |LINE_STRIP
                          :line-loop $ twgl/drawBufferInfo gl buffer-info $ host-number-field |gl.LINE_LOOP gl |LINE_LOOP
                          _ $ do
                            js/console.warn |unknown-draw-mode: $ :draw-mode object
                            twgl/drawBufferInfo gl buffer-info $ host-number-field |gl.LINES gl |LINES
                    when post-effect? $ let
                        effect-x-program $ cached-build-program gl (inline-shader |effect-x.vert) (inline-shader |effect-x.frag)
                        mix-program $ cached-build-program gl (inline-shader |effect-mix.vert) (inline-shader |effect-mix.frag)
                        uv-settings $ calcit.js/&js-object :position $ create-attribute-array
                          [] ([] -1 -1) ([] 1 -1) ([] 1 1) ([] -1 -1) ([] -1 1) ([] 1 1)
                        effect-x-buffer-info $ expect-object |post-effect.buffer $ twgl/createBufferInfoFromArrays gl uv-settings
                        mix-buffer-info $ expect-object |post-effect.buffer $ twgl/createBufferInfoFromArrays gl uv-settings
                      let
                          host gl-host
                        host .disable! $ host-number-field |gl.DEPTH_TEST gl |DEPTH_TEST
                      blur-at-direction gl draw-fb effect-x-fb 1 effect-x-program effect-x-buffer-info
                      blur-at-direction gl effect-x-fb effect-y-fb 0 effect-x-program effect-x-buffer-info
                      blur-at-direction gl effect-y-fb effect-x-fb 1 effect-x-program effect-x-buffer-info
                      blur-at-direction gl effect-x-fb effect-y-fb 0 effect-x-program effect-x-buffer-info
                      blur-at-direction gl effect-y-fb effect-x-fb 1 effect-x-program effect-x-buffer-info
                      blur-at-direction gl effect-x-fb effect-y-fb 0 effect-x-program effect-x-buffer-info
                      ; .!depthFunc gl $ .-LESS gl
                      ; .!depthFunc gl $ .-GREATER gl
                      ; .!depthMask gl true
                      twgl/bindFramebufferInfo gl
                      twgl/resizeCanvasToDisplaySize (host-object-field |gl.canvas gl |canvas) dpr
                      clear-gl! gl
                      let
                          host gl-host
                          program-object $ host-object-field |program.program mix-program |program
                        host .use-program! program-object
                      twgl/setBuffersAndAttributes gl mix-program mix-buffer-info
                      twgl/setUniforms mix-program $ calcit.js/&js-object :draw_tex (framebuffer-first-texture draw-fb) :effect_x_tex $ framebuffer-first-texture effect-y-fb
                      twgl/drawBufferInfo gl mix-buffer-info $ host-number-field |gl.TRIANGLES gl |TRIANGLES
                , &unit
            , &unit
          :schema $ quote $ Fn (-> Unit) (:features :io :js-ffi :state)
        'present-field $ %{} 'CodeEntry
          :code $ quote $ defn present-field (source key)
            match (get source key)
              (:some value)
                if (nil? value) None $ Some value
              (:none) None
          :schema $ quote $ Fn (Map Tag V) Tag
            -> $ Option V
            :generics V
            :open :decode
          :tests $ [] $ %{} 'TestEntry (:name |nil-only)
            :code $ quote $ do
              assert= None $ present-field ({}) :v
              assert= (Some false)
                present-field
                  {} $ :v false
                  , :v
              assert= (Some 0)
                present-field
                  {} $ :v 0
                  , :v
        'refine-strength $ %{} 'CodeEntry
          :code $ quote $ defn refine-strength (x)
            &* x $ sqrt $ abs (&* x 0.02)
          :schema $ quote $ Fn Number (-> Number)
        'reset-canvas-size! $ %{} 'CodeEntry
          :code $ quote $ defn reset-canvas-size! (canvas)
            let
                viewport-data $ viewport
              element-set-attribute! canvas |style $ str |width: (:width viewport-data) |px;height: (:height viewport-data) |px
              , &unit
          :schema $ quote $ Fn DomElementHost (-> Unit)
        'setup-mouse-events! $ %{} 'CodeEntry
          :code $ quote $ defn setup-mouse-events! (canvas)
            calcit.js/set! (.-onclick canvas) handle-screen-click!
            calcit.js/set! (.-onpointerdown canvas) handle-screen-mousedown!
            calcit.js/set! (.-onpointermove canvas) handle-screen-mousemove!
            calcit.js/set! (.-onpointerup canvas) handle-screen-mouseup!
            calcit.js/set! (.-onpointerleave canvas) handle-screen-mouseup!
            , &unit
          :schema $ quote $ Fn DomElementHost (-> Unit) (:features :io :js-ffi :state)
        'traverse-tree $ %{} 'CodeEntry
          :code $ quote $ defn traverse-tree (tree coord cb)
            match tree
              (:object obj)
                do (cb obj coord) &unit
              (:group children)
                do
                  map-indexed children $ fn (idx child)
                    fn-type $ Fn Number SceneTree (-> Unit) (:features :io :js-ffi :state)
                    traverse-tree child (conj coord idx) cb
                  , &unit
          :schema $ quote $ Fn SceneTree (List Number)
            Fn SceneObject (List Number) (-> Unit) (:features :io :js-ffi :state)
            -> Unit
            :features :io :js-ffi :state
        'update-states $ %{} 'CodeEntry
          :code $ quote $ defn update-states (states cursor new-state)
            match (.first cursor)
              (:none)
                assoc states :data $ Some new-state
              (:some k)
                let
                    child $ match
                      get (:children states) k
                      (:some existing) existing
                      (:none) (empty-state-tree)
                    next-child $ update-states child (rest cursor) new-state
                  assoc states :children $ assoc (:children states) k next-child
          :schema $ quote $ Fn StateTree (List Tag) Any (-> StateTree)
          :tests $ [] $ %{} 'TestEntry (:name |state-pair-keeps-payload)
            :code $ quote $ let
                next $ update-states (empty-state-tree) ([] :point) (any:box 42)
                branch $ >> next :point
              assert= ([] :point) (:cursor branch)
              match (:data branch)
                (:some boxed)
                  assert= (Some 42) (any:downcast boxed Number)
                (:none) (assert= true false)
        'window-number $ %{} 'CodeEntry
          :code $ quote $ defn window-number (value fallback)
            fn-type $ Fn (JsNullish JsObject) Number (-> Number) (:features :js-ffi)
            if (js-present? value) (expect-number |window-number value) fallback
          :schema $ quote $ Fn (JsNullish JsObject) Number (-> Number) (:features :js-ffi)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.core $ :require
          touch-control.core :refer $ render-control! ControlState ControlDelta
          triadica.global :refer $ *objects-buffer *gl-context *proxied-dispatch *objects-tree *mouse-holding-paths *uniform-data DispatchOp HitRegion SceneObject SceneTree StateTree empty-state-tree
          triadica.perspective :refer $ *viewer-position *viewer-forward *viewer-upward transform-3d new-lookat-point move-viewer-by! rotate-glance-by! spin-glance-by!
          triadica.hud :refer $ hud-display
          |twgl.js :as twgl
          triadica.math :refer $ c-distance
          triadica.config :refer $ half-pi mobile? post-effect? dpr back-cone-scale inline-shader cached-build-program
          js-ffi.browser :refer $ DomElementHost MouseEventHost viewport element-set-attribute!
          triadica.vector :refer $ &v+ &v- v-normalize v-cross v-length
          js-ffi.contract :refer $ expect-number expect-object object-field
    'triadica.global $ %{} 'FileEntry
      :defs $ {}
        '*gl-context $ %{} 'CodeEntry
          :code $ quote $ defref *gl-context None
          :schema $ quote $ Ref (Option JsObject)
        '*mouse-holding-paths $ %{} 'CodeEntry
          :code $ quote $ defref *mouse-holding-paths
            noted "|handling move events" $ []
          :schema $ quote $ Ref
            List $ List Number
        '*objects-buffer $ %{} 'CodeEntry
          :code $ quote $ defref *objects-buffer ([])
          :schema $ quote $ Ref (List RenderBuffer)
        '*objects-tree $ %{} 'CodeEntry
          :code $ quote $ defref *objects-tree
            noted |tree-for-rendering-and-events $ SceneTree :group $ []
          :schema $ quote $ Ref SceneTree
        '*proxied-dispatch $ %{} 'CodeEntry
          :code $ quote $ defref *proxied-dispatch
            fn (op data)
              fn-type $ Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
              println "|not rendered yet"
          :schema $ quote $ Ref
            Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
        'DispatchOp $ %{} 'CodeEntry
          :code $ quote $ defenum DispatchOp (:action Tag)
            :state $ List Tag
          :schema $ quote EnumDef
        'HitRegion $ %{} 'CodeEntry
          :code $ quote $ defstruct HitRegion
            :position $ List Number
            :radius Number
            :on-hit $ Option $ Fn MouseEventHost
              Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            :on-mousedown $ Option $ Fn MouseEventHost
              Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            :on-mousemove $ Option $ Fn MouseEventHost
              Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
            :on-mouseup $ Option $ Fn MouseEventHost
              Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
              -> Unit
              :features :io :js-ffi :state
          :schema $ quote StructDef
        'RenderBuffer $ %{} 'CodeEntry
          :code $ quote $ defstruct RenderBuffer (:program JsObject) (:buffer JsObject) (:draw-mode Tag)
            :uniforms $ Fn JsObject $ -> JsObject
          :schema $ quote StructDef
        'SceneObject $ %{} 'CodeEntry
          :code $ quote $ defstruct SceneObject (:draw-mode Tag) (:vertex-shader String) (:fragment-shader String)
            :arrays $ Option JsObject
            :get-uniforms $ Option $ Fn (-> JsObject) (:features :js-ffi)
            :hit-region $ Option HitRegion
            :impls SceneObjectOps
          :schema $ quote StructDef
        'SceneObjectOps $ %{} 'CodeEntry
          :code $ quote $ deftrait SceneObjectOps
            .with-draw-mode $ Fn Self Tag $ -> Self
            .with-shaders $ Fn Self String String $ -> Self
            .with-arrays $ Fn Self JsObject $ -> Self
            .with-uniforms $ Fn Self
              Fn (-> JsObject) (:features :js-ffi)
              -> Self
            .with-hit-region $ Fn Self triadica.global/HitRegion $ -> Self
            .as-tree $ Fn Self $ -> triadica.global/SceneTree
          :schema $ quote Trait
        'SceneObjectSceneObjectOps $ %{} 'CodeEntry
          :code $ quote $ defimpl SceneObject SceneObjectOps
            .with-draw-mode $ fn (self draw-mode)
              fn-type $ Fn SceneObject Tag $ -> SceneObject
              assoc self :draw-mode draw-mode
            .with-shaders $ fn (self vertex-shader fragment-shader)
              fn-type $ Fn SceneObject String String $ -> SceneObject
              -> self (assoc :vertex-shader vertex-shader) (assoc :fragment-shader fragment-shader)
            .with-arrays $ fn (self arrays)
              fn-type $ Fn SceneObject JsObject $ -> SceneObject
              assoc self :arrays $ Some arrays
            .with-uniforms $ fn (self get-uniforms)
              fn-type $ Fn SceneObject
                Fn (-> JsObject) (:features :js-ffi)
                -> SceneObject
              assoc self :get-uniforms $ Some get-uniforms
            .with-hit-region $ fn (self region)
              fn-type $ Fn SceneObject HitRegion $ -> SceneObject
              assoc self :hit-region $ Some region
            .as-tree $ fn (self)
              fn-type $ Fn SceneObject $ -> SceneTree
              SceneTree :object self
          :schema $ quote Impl
        'SceneTree $ %{} 'CodeEntry
          :code $ quote $ defenum SceneTree (:object SceneObject)
            :group $ List SceneTree
          :schema $ quote EnumDef
        'StateTree $ %{} 'CodeEntry
          :code $ quote $ defstruct StateTree
            :cursor $ List Tag
            :data $ Option Any
            :children $ Map Tag StateTree
          :schema $ quote StructDef
        'TriadicaPlugin $ %{} 'CodeEntry
          :code $ quote $ deftrait TriadicaPlugin
            .ui $ Fn Self $ -> triadica.global/SceneTree
          :schema $ quote Trait
        'empty-state-tree $ %{} 'CodeEntry
          :code $ quote $ defn empty-state-tree ()
            StateTree :cursor ([]) :data None :children $ {}
          :schema $ quote $ Fn (-> StateTree)
        'hit-region $ %{} 'CodeEntry
          :code $ quote $ defn hit-region (position radius)
            HitRegion :position position :radius radius :on-hit None :on-mousedown None :on-mousemove None :on-mouseup None
          :schema $ quote $ Fn (List Number) Number (-> HitRegion)
        'scene-object $ %{} 'CodeEntry
          :code $ quote $ defn scene-object (draw-mode vertex-shader fragment-shader)
            SceneObject :draw-mode draw-mode :vertex-shader vertex-shader :fragment-shader fragment-shader :arrays None :get-uniforms None :hit-region None
          :schema $ quote $ Fn Tag String String (-> SceneObject)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.global $ :require
          js-ffi.browser :refer $ MouseEventHost
    'triadica.hooks $ %{} 'FileEntry
      :defs $ {}
        'StaticScenePlugin $ %{} 'CodeEntry
          :code $ quote $ defstruct StaticScenePlugin (:tree SceneTree) (:impls TriadicaPlugin)
          :schema $ quote StructDef
        'StaticScenePluginTriadicaPlugin $ %{} 'CodeEntry
          :code $ quote $ defimpl StaticScenePlugin TriadicaPlugin
            .ui $ fn (self)
              fn-type $ Fn StaticScenePlugin $ -> SceneTree
              :tree self
          :schema $ quote Impl
        'TriadicaStateSlot $ %{} 'CodeEntry
          :code $ quote $ defstruct TriadicaStateSlot (:generics S)
            :cursor $ List Tag
            :value S
            :initial S
            :encode $ Fn S $ -> Any
            :dispatch! $ Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
            :impls TriadicaStateSlotOps
          :schema $ quote StructDef
        'TriadicaStateSlotOps $ %{} 'CodeEntry
          :code $ quote $ deftrait TriadicaStateSlotOps (:types State)
            .get $ Fn Self $ -> Self::State
            .cursor $ Fn Self $ -> (List Tag)
            .set! $ Fn Self Self::State (-> Unit) (:features :io :js-ffi :state)
            .update! $ Fn Self
              Fn Self::State $ -> Self::State
              -> Unit
              :features :io :js-ffi :state
            .reset! $ Fn Self (-> Unit) (:features :io :js-ffi :state)
          :schema $ quote Trait
        'TriadicaStateSlotOpsImpl $ %{} 'CodeEntry
          :code $ quote $ defimpl TriadicaStateSlot TriadicaStateSlotOps
            :types $ State S
            .get $ fn (self)
              fn-type $ Fn (TriadicaStateSlot S) (-> S) (:generics S)
              :value self
            .cursor $ fn (self)
              fn-type $ Fn (TriadicaStateSlot S)
                -> $ List Tag
                :generics S
              :cursor self
            .set! $ fn (self next-value)
              fn-type $ Fn (TriadicaStateSlot S) S (-> Unit) (:generics S) (:features :io :js-ffi :state)
              let
                  d! $ :dispatch! self
                  encode $ :encode self
                d!
                  DispatchOp :state $ :cursor self
                  encode next-value
            .update! $ fn (self f)
              fn-type $ Fn (TriadicaStateSlot S)
                Fn S $ -> S
                -> Unit
                :generics S
                :features :io :js-ffi :state
              let
                  d! $ :dispatch! self
                  encode $ :encode self
                  next-value $ f $ :value self
                d!
                  DispatchOp :state $ :cursor self
                  encode next-value
            .reset! $ fn (self)
              fn-type $ Fn (TriadicaStateSlot S) (-> Unit) (:generics S) (:features :io :js-ffi :state)
              let
                  d! $ :dispatch! self
                  encode $ :encode self
                d!
                  DispatchOp :state $ :cursor self
                  encode $ :initial self
          :schema $ quote Impl
        'bind-states-op $ %{} 'CodeEntry
          :code $ quote $ defn bind-states-op (states k)
            DispatchOp :state $ :cursor $ >> states k
          :schema $ quote $ Fn StateTree Tag (-> DispatchOp)
        'dispatch-state! $ %{} 'CodeEntry
          :code $ quote $ defn dispatch-state! (d! cursor next-value)
            d! (DispatchOp :state cursor) next-value
          :schema $ quote $ Fn
            Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
            List Tag
            , Any (-> Unit) (:features :io :js-ffi :state)
        'render-plugin $ %{} 'CodeEntry
          :code $ quote $ defn render-plugin (plugin) (.ui plugin)
          :schema $ quote $ Fn P (-> SceneTree) (:generics P)
            :where $ P TriadicaPlugin
          :tests $ [] $ %{} 'TestEntry (:name |scene-object-ops-and-plugin)
            :code $ quote $ let
                region $ hit-region ([] 1 2 3) 12
                obj $ -> (scene-object :lines |v0 |f0) (.with-draw-mode :triangles) (.with-shaders |v1 |f1) (.with-hit-region region)
                tree $ .as-tree obj
                plugin $ StaticScenePlugin :tree tree
                boxed $ dyn:box plugin TriadicaPlugin
              assert= :triangles $ :draw-mode obj
              assert= |v1 $ :vertex-shader obj
              assert= |f1 $ :fragment-shader obj
              assert= (Some region) (:hit-region obj)
              assert= tree $ render-plugin plugin
              assert= tree $ .ui boxed
        'use-number $ %{} 'CodeEntry
          :code $ quote $ defn use-number (states k initial d!)
            use-state-slot states k initial
              fn (boxed)
                fn-type $ Fn Any $ -> (Option Number)
                any:downcast boxed Number
              fn (v)
                fn-type $ Fn Number $ -> Any
                any:box v
              , d!
          :schema $ quote $ Fn StateTree Tag Number
            Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
            -> $ TriadicaStateSlot Number
          :tests $ [] $ %{} 'TestEntry (:name |number-slot-nested-cursor)
            :code $ quote $ let
                *states $ ref $ empty-state-tree
                d! $ fn (op data)
                  fn-type $ Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
                  match op
                    (:state cursor)
                      do
                        reset! *states $ update-states @*states cursor data
                        , &unit
                    (:action _tag) &unit
                sub0 $ >> @*states :panel
                slot0 $ use-number sub0 :zoom 1.5 d!
              assert= 1.5 $ .get slot0
              assert= ([] :panel :zoom) (.cursor slot0)
              .update! slot0 $ fn (x)
                fn-type $ Fn Number $ -> Number
                + x 2.5
              let
                  slot1 $ use-number (>> @*states :panel) :zoom 1.5 d!
                assert= 4 $ .get slot1
                dispatch-state! d! (.cursor slot1) (any:box 10)
              let
                  slot2 $ use-number (>> @*states :panel) :zoom 1.5 d!
                assert= 10 $ .get slot2
                .reset! slot2
              let
                  slot3 $ use-number (>> @*states :panel) :zoom 1.5 d!
                assert= 1.5 $ .get slot3
        'use-state-slot $ %{} 'CodeEntry
          :code $ quote $ defn use-state-slot (states k initial decode encode d!)
            let
                branch $ >> states k
                current $ match (:data branch)
                  (:some boxed)
                    .unwrap-or (decode boxed) initial
                  (:none) initial
              TriadicaStateSlot :cursor (:cursor branch) :value current :initial initial :encode encode :dispatch! d!
          :schema $ quote $ Fn StateTree Tag S
            Fn Any $ -> $ Option S
            Fn S $ -> Any
            Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
            -> $ TriadicaStateSlot S
            :generics S
        'use-toggle $ %{} 'CodeEntry
          :code $ quote $ defn use-toggle (states k initial d!)
            use-state-slot states k initial
              fn (boxed)
                fn-type $ Fn Any $ -> (Option Bool)
                any:downcast boxed Bool
              fn (v)
                fn-type $ Fn Bool $ -> Any
                any:box v
              , d!
          :schema $ quote $ Fn StateTree Tag Bool
            Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
            -> $ TriadicaStateSlot Bool
          :tests $ [] $ %{} 'TestEntry (:name |toggle-slot-roundtrip)
            :code $ quote $ let
                *states $ ref $ empty-state-tree
                d! $ fn (op data)
                  fn-type $ Fn DispatchOp Any (-> Unit) (:features :io :js-ffi :state)
                  match op
                    (:state cursor)
                      do
                        reset! *states $ update-states @*states cursor data
                        , &unit
                    (:action _tag) &unit
                slot0 $ use-toggle @*states :visible false d!
              assert= false $ .get slot0
              assert= ([] :visible) (.cursor slot0)
              assert=
                DispatchOp :state $ [] :visible
                bind-states-op @*states :visible
              .set! slot0 true
              let
                  slot1 $ use-toggle @*states :visible false d!
                assert= true $ .get slot1
                .update! slot1 $ fn (v)
                  fn-type $ Fn Bool $ -> Bool
                  not v
              let
                  slot2 $ use-toggle @*states :visible false d!
                assert= false $ .get slot2
                .set! slot2 true
              let
                  slot3 $ use-toggle @*states :visible false d!
                assert= true $ .get slot3
                .reset! slot3
              let
                  slot4 $ use-toggle @*states :visible false d!
                assert= false $ .get slot4
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.hooks $ :require
          triadica.global :refer $ DispatchOp HitRegion SceneObject SceneTree StateTree TriadicaPlugin empty-state-tree hit-region scene-object
          triadica.core :refer $ >> update-states
    'triadica.hud $ %{} 'FileEntry
      :defs $ {}
        '*debug-info $ %{} 'CodeEntry
          :code $ quote $ defref *debug-info ({})
          :schema $ quote $ Ref
            Map String $ List Number
        'css-debug $ %{} 'CodeEntry
          :code $ quote $ def css-debug "|color: white; font-family: menlo,monospace; padding: 6px 8px; border-radius: 6px; position: absolute; top: 0; left: 0; margin: 0; font-size: 10px; line-height: 1.5; background-color: hsla(0,0%,40%,0.4);"
          :schema $ quote String
        'hud-display $ %{} 'CodeEntry
          :code $ quote $ defn hud-display (name content) (swap! *debug-info assoc name content)
            let
                target $ js/document.querySelector |#debug
              when (js-present? target)
                let
                    element $ js-cast target 'js-ffi.browser/DomElementHost
                  calcit.js/set! (.-inner-html element)
                    trim $ format-cirru-edn @*debug-info
            , content
          :schema $ quote $ Fn String (List Number)
            -> $ List Number
            :features :js-ffi :state
        'inject-hud! $ %{} 'CodeEntry
          :code $ quote $ defn inject-hud! ()
            match (query-selector |body)
              (:none) &unit
              (:some body)
                let
                    el $ create-element |pre
                  element-set-attribute! el |id |debug
                  element-set-attribute! el |style css-debug
                  append-child! body el
                  , &unit
          :schema $ quote $ Fn (-> Unit)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.hud $ :require
          js-ffi.browser :refer $ query-selector create-element element-set-attribute! append-child!
    'triadica.math $ %{} 'FileEntry
      :defs $ {}
        'c-distance $ %{} 'CodeEntry
          :code $ quote $ defn c-distance (p1 p2)
            let[] (x y) p1 $ let[] (a b) p2 $ sqrt
              +
                pow (- x a) 2
                pow (- y b) 2
          :schema $ quote $ Fn (List Number) (List Number) (-> Number)
        'fibo-grid-n $ %{} 'CodeEntry
          :code $ quote $ defn fibo-grid-n (n total)
            let
                z $ dec $ &/
                  dec $ &* 2 n
                  , total
                t $ sqrt $ &- 1 (&* z z)
                t2 $ * 2 &PI n phi
                x $ &* t $ cos t2
                y $ &* t $ sin t2
              [] x y z
          :schema $ quote $ Fn Number Number
            -> $ List Number
            :features :js-ffi
        'fibo-grid-range $ %{} 'CodeEntry
          :code $ quote $ defn fibo-grid-range (total)
            -> (range total)
              map $ fn (n)
                fibo-grid-n (inc n) total
          :schema $ quote $ Fn Number
            -> $ List $ List Number
        'phi $ %{} 'CodeEntry
          :code $ quote $ def phi
            * 0.5 $ dec $ sqrt 5
          :schema $ quote Number
        'rotate-3d-fn $ %{} 'CodeEntry
          :code $ quote $ defn rotate-3d-fn (origin axis angle)
            let
                axis-0 $ v-normalize axis
                cos-d $ cos angle
                sin-d $ sin angle
              defn rotate-3d-apply (p)
                let
                    p-v $ &v- p origin
                    h $ v-dot axis-0 p-v
                    h-v $ v-scale axis-0 h
                    flat-p-v $ &v- p-v h-v
                    rot-direction $ v-normalize $ v-cross flat-p-v axis-0
                    rot-v $ v-scale rot-direction $ v-length flat-p-v
                  v+ origin h-v (v-scale flat-p-v cos-d) (v-scale rot-v sin-d)
          :schema $ quote $ Fn (List Number) (List Number) Number
            -> $ Fn (List Number)
              -> $ List Number
              :features :io
            :features :io :js-ffi
        'square $ %{} 'CodeEntry
          :code $ quote $ defn square (x) (&* x x)
          :schema $ quote $ Fn Number (-> Number)
        'sum-squares $ %{} 'CodeEntry
          :code $ quote $ defn sum-squares (a b)
            &+ (&* a a) (&* b b)
          :schema $ quote $ Fn Number Number (-> Number)
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.math $ :require
          triadica.core :refer $ new-lookat-point
          triadica.hud :refer $ hud-display
          triadica.global :refer $ *viewer-position
          triadica.config :refer $ back-cone-scale
          triadica.vector :refer $ v-normalize &v- v- v-dot v-cross v-scale v-length v+ &v+
    'triadica.perspective $ %{} 'FileEntry
      :defs $ {}
        '*viewer-forward $ %{} 'CodeEntry
          :code $ quote $ defref *viewer-forward ([] 0 0 -1)
          :schema $ quote $ Ref (List Number)
        '*viewer-position $ %{} 'CodeEntry
          :code $ quote $ defref *viewer-position ([] 0 0 400)
          :schema $ quote $ Ref (List Number)
        '*viewer-upward $ %{} 'CodeEntry
          :code $ quote $ defref *viewer-upward ([] 0 1 0)
          :schema $ quote $ Ref (List Number)
        'move-viewer-by! $ %{} 'CodeEntry
          :code $ quote $ defn move-viewer-by! (x0 y0 z0)
            let
                dv $ to-viewer-axis x0 y0 z0
                position @*viewer-position
              reset! *viewer-position $ &v+ position dv
              ; println ([] x0 y0 z0) |=> $ [] dx dy dz
            , &unit
          :schema $ quote $ Fn Number Number Number (-> Unit) (:features :state)
        'new-lookat-point $ %{} 'CodeEntry
          :code $ quote $ defn new-lookat-point () (v-scale @*viewer-forward 600)
          :schema $ quote $ Fn
            -> $ List Number
            :features :state
        'rotate-glance-by! $ %{} 'CodeEntry
          :code $ quote $ defn rotate-glance-by! (x y)
            if (not= x 0)
              let
                  da $ * x 0.1
                  forward @*viewer-forward
                  upward @*viewer-upward
                  rightward $ v-cross upward forward
                reset! *viewer-forward $ &v+
                  v-scale forward $ cos da
                  v-scale rightward $ sin da
            if (not= y 0)
              let
                  da $ * y 0.1
                  forward @*viewer-forward
                  upward @*viewer-upward
                reset! *viewer-forward $ &v+
                  v-scale forward $ cos da
                  v-scale upward $ sin da
                reset! *viewer-upward $ &v+
                  v-scale upward $ cos da
                  v-scale forward $ negate $ sin da
            , &unit
          :schema $ quote $ Fn Number Number (-> Unit) (:features :js-ffi :state)
        'spin-glance-by! $ %{} 'CodeEntry
          :code $ quote $ defn spin-glance-by! (v)
            if (not= v 0)
              let
                  da $ * v 0.1
                  forward @*viewer-forward
                  upward @*viewer-upward
                  rightward $ v-cross upward forward
                reset! *viewer-upward $ &v+
                  v-scale upward $ cos da
                  v-scale rightward $ sin da
            , &unit
          :schema $ quote $ Fn Number (-> Unit) (:features :js-ffi :state)
        'to-viewer-axis $ %{} 'CodeEntry
          :code $ quote $ defn to-viewer-axis (x y z)
            ; "|converting from WebGL coordinate to object coordinate"
            let
                forward @*viewer-forward
                upward @*viewer-upward
                rightward $ v-cross upward forward
              &v+
                &v+
                  v-scale rightward $ negate x
                  v-scale upward y
                v-scale forward $ negate z
          :schema $ quote $ Fn Number Number Number
            -> $ List Number
            :features :state
        'transform-3d $ %{} 'CodeEntry
          :code $ quote $ defn transform-3d (p0)
            let
                point $ &v- p0 @*viewer-position
                look-distance $ new-lookat-point
                upward @*viewer-upward
                rightward $ v-cross upward @*viewer-forward
                s $ noted "|size factor of light cone in negative direction" back-cone-scale
                r $ &/ (v-dot point look-distance)
                  +
                    square $ .unwrap-or (nth look-distance 0) 0
                    square $ .unwrap-or (nth look-distance 1) 0
                    square $ .unwrap-or (nth look-distance 2) 0
                screen_scale $ &/ (&+ s 1) (&+ r s)
                y' $ &* (v-dot point upward) screen_scale
                x' $ negate $ &* (v-dot point rightward) screen_scale
                z' r
              ; println $ [] x' y' z'
              ; -> ([] x' y' z')
                update 1 $ fn (v)
                  -> v (/ js/window.innerHeight) (* js/window.innerWidth)
                map $ fn (p) p
              [] x' y' z'
          :schema $ quote $ Fn (List Number)
            -> $ List Number
            :features :js-ffi :state
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.perspective $ :require
          triadica.math :refer $ square sum-squares
          triadica.config :refer $ back-cone-scale half-pi
          triadica.vector :refer $ v-cross v-scale v-dot &v- &v+
    'triadica.vector $ %{} 'FileEntry
      :defs $ {}
        '&v+ $ %{} 'CodeEntry
          :code $ quote $ defn &v+ (a b)
            from-v3 $ qv/&v+ (to-v3 a) (to-v3 b)
          :schema $ quote $ Fn (List Number) (List Number)
            -> $ List Number
        '&v- $ %{} 'CodeEntry
          :code $ quote $ defn &v- (a b)
            from-v3 $ qv/&v- (to-v3 a) (to-v3 b)
          :schema $ quote $ Fn (List Number) (List Number)
            -> $ List Number
        'from-v3 $ %{} 'CodeEntry
          :code $ quote $ defn from-v3 (v)
            match v $
              :v3 x y z
              [] x y z
          :schema $ quote $ Fn qv/V3
            -> $ List Number
        'to-v3 $ %{} 'CodeEntry
          :code $ quote $ defn to-v3 (xs)
            let[] (x y z) xs $ qv/v3 x y z
          :schema $ quote $ Fn (List Number) (-> qv/V3)
          :tests $ [] $ %{} 'TestEntry (:name |round-trips-list-vectors)
            :code $ quote $ is
              = ([] 1 2 3)
                from-v3 $ to-v3 $ [] 1 2 3
            :tags $ #{} :unit :vector
        'v+ $ %{} 'CodeEntry
          :code $ quote $ defmacro v+ (& xs)
            match (destruct-list xs)
              (:none)
                quote $ [] 0 0 0
              (:some head tail)
                foldl tail head $ fn (acc item)
                  fn-type $ Fn Syntax Syntax $ -> Syntax
                  quasiquote $ triadica.vector/&v+ ~acc ~item
          :schema $ quote $ Macro (& Syntax)
            -> $ Expr $ List Number
        'v- $ %{} 'CodeEntry
          :code $ quote $ defmacro v- (x & xs)
            foldl xs x $ fn (acc item)
              fn-type $ Fn Syntax Syntax $ -> Syntax
              quasiquote $ triadica.vector/&v- ~acc ~item
          :schema $ quote $ Macro Syntax (& Syntax)
            -> $ Expr $ List Number
        'v-cross $ %{} 'CodeEntry
          :code $ quote $ defn v-cross (a b)
            from-v3 $ qv/v-cross (to-v3 a) (to-v3 b)
          :schema $ quote $ Fn (List Number) (List Number)
            -> $ List Number
        'v-dot $ %{} 'CodeEntry
          :code $ quote $ defn v-dot (a b)
            qv/v-dot (to-v3 a) (to-v3 b)
          :schema $ quote $ Fn (List Number) (List Number) (-> Number)
          :tests $ [] $ %{} 'TestEntry (:name |dots-list-vectors)
            :code $ quote $ is
              = 32 $ v-dot ([] 1 2 3) ([] 4 5 6)
            :tags $ #{} :unit :vector
        'v-length $ %{} 'CodeEntry
          :code $ quote $ defn v-length (v)
            qv/v-length $ to-v3 v
          :schema $ quote $ Fn (List Number) (-> Number)
        'v-normalize $ %{} 'CodeEntry
          :code $ quote $ defn v-normalize (v)
            from-v3 $ qv/v-normalize $ to-v3 v
          :schema $ quote $ Fn (List Number)
            -> $ List Number
            :features :io
        'v-scale $ %{} 'CodeEntry
          :code $ quote $ defn v-scale (v n)
            from-v3 $ qv/v-scale (to-v3 v) n
          :schema $ quote $ Fn (List Number) Number
            -> $ List Number
          :tests $ [] $ %{} 'TestEntry (:name |scales-list-vectors)
            :code $ quote $ is
              = ([] 2 4 6)
                v-scale ([] 1 2 3) 2
            :tags $ #{} :unit :vector
      :ns $ %{} 'NsEntry $ :code
        quote $ ns triadica.vector $ :require (quaternion.vector :as qv)
          calcit.test :refer $ is
