/*
*  Copyright (c) 2014-2023 Object Builder <https://github.com/ottools/ObjectBuilder>
*
*  First-class hierarchy node for the PokeMyth category tree.
*  Intermediate nodes (Corpses, Walls, Nature, …) are UI/registry groups only.
*  DAT/SPR sections are leaves with their own clientId space.
*/

package otlib.things
{
    public class CategoryNode
    {
        /** Stable key ("item", "corpses", "corpseBase", …). */
        public var key:String;

        /** Parent node key. Empty for sidebar roots. */
        public var parentKey:String;

        /** UI/registry group — not a DAT section. */
        public var isGroup:Boolean;

        /** True when this node is a DAT/SPR section with its own clientId space. */
        public var isDatSection:Boolean;

        /** Shown as a left-hand sidebar root. */
        public var showInSidebar:Boolean;

        /** Leaf descriptor. Null for groups. */
        public var definition:CategoryDefinition;

        public var children:Vector.<CategoryNode>;

        public function CategoryNode(
            key:String = null,
            parentKey:String = "",
            isGroup:Boolean = false,
            isDatSection:Boolean = false,
            showInSidebar:Boolean = false,
            definition:CategoryDefinition = null)
        {
            this.key = key;
            this.parentKey = parentKey ? parentKey : "";
            this.isGroup = isGroup;
            this.isDatSection = isDatSection;
            this.showInSidebar = showInSidebar;
            this.definition = definition;
            this.children = new Vector.<CategoryNode>();
        }

        public function get isLeaf():Boolean
        {
            return isDatSection && !isGroup;
        }

        /** Wire section id, or -1 for groups. */
        public function get datId():int
        {
            return (definition && isDatSection) ? int(definition.id) : -1;
        }

        public function addChild(child:CategoryNode):CategoryNode
        {
            if (child)
            {
                child.parentKey = key;
                children.push(child);
            }
            return child;
        }

        public function findChild(childKey:String):CategoryNode
        {
            for (var i:uint = 0; i < children.length; i++)
            {
                if (children[i].key == childKey)
                    return children[i];
            }
            return null;
        }
    }
}
