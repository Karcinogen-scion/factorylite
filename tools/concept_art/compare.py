"""Render the 3x Rotate mockup in the current style, for side-by-side comparison."""
import sys
import scene as SC
out = sys.argv[1]
world = SC.render_world(0)
SC.gameplay(world, 240, 240).save(out, 3)
