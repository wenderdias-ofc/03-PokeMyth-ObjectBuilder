package ob.ui
{
    import mx.core.ILayoutElement;

    import spark.layouts.supportClasses.LayoutBase;

    /**
     * Left-to-right row that wraps to the next line using each child's own width.
     * Column widths are not stretched, so controls stay 12px apart.
     */
    public class FlowLayout extends LayoutBase
    {
        public var horizontalGap:Number = 12;
        public var verticalGap:Number = 6;
        public var paddingLeft:Number = 0;
        public var paddingRight:Number = 0;
        public var paddingTop:Number = 0;
        public var paddingBottom:Number = 0;

        override public function measure():void
        {
            var width:Number = paddingLeft + paddingRight;
            var height:Number = paddingTop + paddingBottom;
            var rowWidth:Number = paddingLeft;
            var rowHeight:Number = 0;
            var limit:Number = this.target ? this.target.width : 0;
            if (limit < 1)
                limit = 10000;

            var n:int = this.target.numElements;
            for (var i:int = 0; i < n; i++)
            {
                var el:ILayoutElement = this.target.getElementAt(i);
                if (!el || !el.includeInLayout)
                    continue;
                var ew:Number = el.getPreferredBoundsWidth();
                var eh:Number = el.getPreferredBoundsHeight();
                if (rowWidth > paddingLeft && rowWidth + ew > limit - paddingRight)
                {
                    width = Math.max(width, rowWidth - horizontalGap + paddingRight);
                    height += rowHeight + verticalGap;
                    rowWidth = paddingLeft;
                    rowHeight = 0;
                }
                rowWidth += ew + horizontalGap;
                if (eh > rowHeight)
                    rowHeight = eh;
            }
            width = Math.max(width, rowWidth - horizontalGap + paddingRight);
            height += rowHeight;
            this.target.measuredWidth = width;
            this.target.measuredHeight = height;
            this.target.measuredMinWidth = 0;
            this.target.measuredMinHeight = height;
        }

        override public function updateDisplayList(unscaledWidth:Number, unscaledHeight:Number):void
        {
            var x:Number = paddingLeft;
            var y:Number = paddingTop;
            var rowHeight:Number = 0;
            var limit:Number = unscaledWidth - paddingRight;

            var n:int = this.target.numElements;
            for (var i:int = 0; i < n; i++)
            {
                var el:ILayoutElement = this.target.getElementAt(i);
                if (!el || !el.includeInLayout)
                    continue;
                var ew:Number = el.getPreferredBoundsWidth();
                var eh:Number = el.getPreferredBoundsHeight();
                if (x > paddingLeft && x + ew > limit && limit > ew)
                {
                    x = paddingLeft;
                    y += rowHeight + verticalGap;
                    rowHeight = 0;
                }
                el.setLayoutBoundsSize(ew, eh);
                el.setLayoutBoundsPosition(x, y);
                x += ew + horizontalGap;
                if (eh > rowHeight)
                    rowHeight = eh;
            }
        }
    }
}
